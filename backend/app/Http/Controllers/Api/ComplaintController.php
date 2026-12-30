<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Complaint;
use App\Services\AuditService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class ComplaintController extends Controller
{
    private const CATEGORIES = [
        'safety',
        'harassment',
        'fraud',
        'service_quality',
        'payment',
        'other',
    ];

    private const TRANSITIONS = [
        'open' => ['in_review', 'resolved', 'dismissed'],
        'in_review' => ['resolved', 'dismissed'],
    ];

    public function __construct(private AuditService $audit) {}

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'reported_user_id' => ['required', 'integer', 'exists:users,id'],
            'ride_id' => ['nullable', 'integer', 'min:1'],
            'category' => ['required', Rule::in(self::CATEGORIES)],
            'description' => ['required', 'string', 'min:10', 'max:5000'],
        ]);

        abort_if(
            (int) $data['reported_user_id'] === (int) $request->user()->id,
            422,
            'Vous ne pouvez pas déposer une plainte contre vous-même.'
        );

        $complaint = DB::transaction(function () use ($data, $request) {
            $complaint = Complaint::create([
                'reporter_id' => $request->user()->id,
                'reported_user_id' => $data['reported_user_id'],
                'ride_id' => $data['ride_id'] ?? null,
                'category' => $data['category'],
                'description' => $data['description'],
                'status' => 'open',
            ]);

            $complaint->events()->create([
                'actor_id' => $request->user()->id,
                'event_type' => 'created',
                'to_status' => $complaint->status,
                'note' => 'Plainte déposée.',
            ]);

            $this->audit->log($request->user(), 'complaint.created', $complaint, [
                'category' => $complaint->category,
                'reported_user_id' => $complaint->reported_user_id,
            ], $request);

            return $complaint;
        });

        return ApiResponse::success($this->serialize($complaint->load(['reporter', 'reportedUser', 'events.actor'])), 'Plainte enregistrée.', 201);
    }

    public function mine(Request $request): JsonResponse
    {
        $complaints = Complaint::query()
            ->where('reporter_id', $request->user()->id)
            ->with(['reportedUser:id,first_name,last_name', 'events.actor:id,first_name,last_name'])
            ->latest()
            ->paginate(20)
            ->through(fn (Complaint $complaint) => $this->serialize($complaint));

        return ApiResponse::success($complaints);
    }

    public function showMine(Request $request, Complaint $complaint): JsonResponse
    {
        abort_unless($complaint->reporter_id === $request->user()->id, 404, 'Plainte introuvable.');

        return ApiResponse::success(
            $this->serialize($complaint->load(['reportedUser', 'events.actor']))
        );
    }

    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'status' => ['nullable', Rule::in(['open', 'in_review', 'resolved', 'dismissed'])],
            'category' => ['nullable', Rule::in(self::CATEGORIES)],
            'reported_user_id' => ['nullable', 'integer', 'exists:users,id'],
        ]);

        $complaints = Complaint::query()
            ->with([
                'reporter:id,first_name,last_name,email',
                'reportedUser:id,first_name,last_name,email',
                'events.actor:id,first_name,last_name',
            ])
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->when($data['category'] ?? null, fn ($query, $category) => $query->where('category', $category))
            ->when($data['reported_user_id'] ?? null, fn ($query, $userId) => $query->where('reported_user_id', $userId))
            ->latest()
            ->paginate(20)
            ->through(fn (Complaint $complaint) => $this->serialize($complaint));

        return ApiResponse::success($complaints);
    }

    public function updateStatus(Request $request, Complaint $complaint): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', Rule::in(['in_review', 'resolved', 'dismissed'])],
            'note' => ['nullable', 'string', 'max:2000'],
            'resolution' => ['required_if:status,resolved,dismissed', 'nullable', 'string', 'min:10', 'max:2000'],
        ]);

        abort_unless(
            in_array($data['status'], self::TRANSITIONS[$complaint->status] ?? [], true),
            422,
            'Cette transition de statut n’est pas autorisée.'
        );

        $fromStatus = $complaint->status;
        DB::transaction(function () use ($complaint, $data, $fromStatus, $request) {
            $complaint->update([
                'status' => $data['status'],
                'resolution' => $data['resolution'] ?? null,
                'resolved_by' => in_array($data['status'], ['resolved', 'dismissed'], true)
                    ? $request->user()->id
                    : null,
                'resolved_at' => in_array($data['status'], ['resolved', 'dismissed'], true)
                    ? now()
                    : null,
            ]);

            $complaint->events()->create([
                'actor_id' => $request->user()->id,
                'event_type' => 'status_changed',
                'from_status' => $fromStatus,
                'to_status' => $data['status'],
                'note' => $data['note'] ?? $data['resolution'] ?? null,
            ]);

            $this->audit->log($request->user(), 'complaint.status_changed', $complaint, [
                'from_status' => $fromStatus,
                'to_status' => $data['status'],
            ], $request);
        });

        return ApiResponse::success(
            $this->serialize($complaint->fresh()->load(['reporter', 'reportedUser', 'resolver', 'events.actor'])),
            'Statut de la plainte mis à jour.'
        );
    }

    private function serialize(Complaint $complaint): array
    {
        return [
            'id' => $complaint->id,
            'reporter' => $this->serializeUser($complaint->reporter),
            'reported_user' => $this->serializeUser($complaint->reportedUser),
            'ride_id' => $complaint->ride_id,
            'category' => $complaint->category,
            'description' => $complaint->description,
            'status' => $complaint->status,
            'resolution' => $complaint->resolution,
            'resolver' => $this->serializeUser($complaint->resolver),
            'resolved_at' => $complaint->resolved_at,
            'events' => $complaint->relationLoaded('events')
                ? $complaint->events->map(fn ($event) => [
                    'id' => $event->id,
                    'actor' => $this->serializeUser($event->actor),
                    'event_type' => $event->event_type,
                    'from_status' => $event->from_status,
                    'to_status' => $event->to_status,
                    'note' => $event->note,
                    'created_at' => $event->created_at,
                ])->values()
                : [],
            'created_at' => $complaint->created_at,
            'updated_at' => $complaint->updated_at,
        ];
    }

    private function serializeUser(?\App\Models\User $user): ?array
    {
        if (! $user) {
            return null;
        }

        return [
            'id' => $user->id,
            'first_name' => $user->first_name,
            'last_name' => $user->last_name,
            'email' => $user->email,
        ];
    }
}
