<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\AuditLog;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class PaymentController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        abort_unless($request->user()->hasRole('client'), 403, 'Seul un client peut initier un paiement.');

        $data = $request->validate([
            'ride_id' => ['nullable', 'integer', 'min:1'],
            'driver_id' => ['required', 'integer', 'exists:users,id'],
            'amount' => ['required', 'numeric', 'min:1', 'max:10000000'],
            'method' => ['required', Rule::in(['cash', 'mobile_money'])],
            'phone' => ['required_if:method,mobile_money', 'nullable', 'string', 'max:30'],
            'provider' => ['required_if:method,mobile_money', 'nullable', 'string', 'max:50'],
            'provider_reference' => ['nullable', 'string', 'max:100', 'unique:payments,provider_reference'],
        ]);

        $driver = User::findOrFail($data['driver_id']);
        abort_unless($driver->hasRole('driver') && $driver->driver?->status === 'approved', 422, 'Le conducteur doit être approuvé.');

        $payment = Payment::create([
            'client_id' => $request->user()->id,
            'driver_id' => $driver->id,
            'ride_id' => $data['ride_id'] ?? null,
            'amount' => $data['amount'],
            'currency' => 'XAF',
            'method' => $data['method'],
            'status' => Payment::STATUS_PENDING,
            'provider' => $data['provider'] ?? null,
            'provider_reference' => $data['provider_reference'] ?? null,
            'phone' => $data['phone'] ?? null,
        ]);

        $this->audit($request, 'payment.initiated', $payment);

        return ApiResponse::success($this->serialize($payment), 'Paiement initié.', 201);
    }

    public function mine(Request $request): JsonResponse
    {
        $payments = Payment::query()
            ->where(function ($query) use ($request) {
                $query->where('client_id', $request->user()->id)
                    ->orWhere('driver_id', $request->user()->id);
            })
            ->latest()
            ->paginate(20);

        return ApiResponse::success([
            'data' => $payments->getCollection()->map(fn (Payment $payment) => $this->serialize($payment))->values(),
            'current_page' => $payments->currentPage(),
            'last_page' => $payments->lastPage(),
            'total' => $payments->total(),
        ]);
    }

    public function show(Request $request, Payment $payment): JsonResponse
    {
        $this->authorizeView($request, $payment);
        return ApiResponse::success($this->serialize($payment));
    }

    public function confirm(Request $request, Payment $payment): JsonResponse
    {
        abort_unless(
            $request->user()->hasRole('super_admin')
            || $request->user()->hasRole('admin')
            || ($request->user()->id === $payment->driver_id && $payment->method === 'cash'),
            403,
            'Vous ne pouvez pas confirmer ce paiement.'
        );

        abort_unless($payment->status === Payment::STATUS_PENDING, 422, 'Ce paiement ne peut plus être confirmé.');

        $payment = DB::transaction(function () use ($payment) {
            $payment->lockForUpdate();
            $payment->refresh();
            abort_unless($payment->status === Payment::STATUS_PENDING, 422, 'Ce paiement ne peut plus être confirmé.');

            $payment->update([
                'status' => Payment::STATUS_COMPLETED,
                'receipt_number' => $payment->receipt_number ?? 'MS-' . now()->format('Ymd') . '-' . strtoupper(substr(hash('sha256', (string) $payment->id), 0, 8)),
                'paid_at' => now(),
            ]);

            return $payment;
        });

        $this->audit($request, 'payment.completed', $payment);
        return ApiResponse::success($this->serialize($payment), 'Paiement confirmé.');
    }

    public function cancel(Request $request, Payment $payment): JsonResponse
    {
        abort_unless(
            $request->user()->id === $payment->client_id,
            403,
            'Seul le client ayant initié le paiement peut l’annuler.'
        );
        abort_unless($payment->status === Payment::STATUS_PENDING, 422, 'Ce paiement ne peut plus être annulé.');

        $payment->update([
            'status' => Payment::STATUS_CANCELLED,
            'cancelled_at' => now(),
        ]);

        $this->audit($request, 'payment.cancelled', $payment);
        return ApiResponse::success($this->serialize($payment), 'Paiement annulé.');
    }

    public function refund(Request $request, Payment $payment): JsonResponse
    {
        abort_unless(
            $request->user()->hasRole('super_admin') || $request->user()->hasRole('admin'),
            403,
            'Seul un administrateur peut rembourser un paiement.'
        );
        abort_unless($payment->status === Payment::STATUS_COMPLETED, 422, 'Seul un paiement confirmé peut être remboursé.');

        $payment->update([
            'status' => Payment::STATUS_REFUNDED,
            'refunded_at' => now(),
        ]);

        $this->audit($request, 'payment.refunded', $payment);
        return ApiResponse::success($this->serialize($payment), 'Paiement remboursé.');
    }

    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'status' => ['nullable', Rule::in([
                Payment::STATUS_PENDING,
                Payment::STATUS_COMPLETED,
                Payment::STATUS_CANCELLED,
                Payment::STATUS_FAILED,
                Payment::STATUS_REFUNDED,
            ])],
        ]);

        $payments = Payment::query()
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->latest()
            ->paginate(20);

        return ApiResponse::success([
            'data' => $payments->getCollection()->map(fn (Payment $payment) => $this->serialize($payment))->values(),
            'current_page' => $payments->currentPage(),
            'last_page' => $payments->lastPage(),
            'total' => $payments->total(),
        ]);
    }

    private function authorizeView(Request $request, Payment $payment): void
    {
        $allowed = $request->user()->id === $payment->client_id
            || $request->user()->id === $payment->driver_id
            || $request->user()->hasRole('admin')
            || $request->user()->hasRole('super_admin');

        abort_unless($allowed, 403, 'Accès refusé.');
    }

    private function audit(Request $request, string $action, Payment $payment): void
    {
        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => $action,
            'subject_type' => Payment::class,
            'subject_id' => $payment->id,
            'ip_address' => $request->ip(),
            'details' => [
                'status' => $payment->status,
                'amount' => $payment->amount,
                'method' => $payment->method,
            ],
        ]);
    }

    private function serialize(Payment $payment): array
    {
        return [
            'id' => $payment->id,
            'ride_id' => $payment->ride_id,
            'client_id' => $payment->client_id,
            'driver_id' => $payment->driver_id,
            'amount' => $payment->amount,
            'currency' => $payment->currency,
            'method' => $payment->method,
            'status' => $payment->status,
            'provider' => $payment->provider,
            'provider_reference' => $payment->provider_reference,
            'receipt_number' => $payment->receipt_number,
            'paid_at' => $payment->paid_at,
            'cancelled_at' => $payment->cancelled_at,
            'refunded_at' => $payment->refunded_at,
        ];
    }
}
