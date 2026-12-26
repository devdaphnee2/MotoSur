<?php

namespace App\Http\Controllers\Api\Admin;

use App\Events\DriverApproved;
use App\Events\DriverRejected;
use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Driver;
use App\Models\DriverApplication;
use App\Models\Vehicle;
use App\Services\DocumentStorageService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\URL;

class ApplicationReviewController extends Controller
{
    public function __construct(private DocumentStorageService $documents) {}

    public function index(Request $request): JsonResponse
    {
        $applications = DriverApplication::query()
            ->with(['user.region', 'syndicat', 'documents'])
            ->when($request->query('status'), fn ($query, $status) => $query->where('status', $status))
            ->latest('submitted_at')
            ->paginate((int) $request->integer('per_page', 20));

        return ApiResponse::success($applications);
    }

    public function show(DriverApplication $application): JsonResponse
    {
        return ApiResponse::success(
            $application->load(['user.region', 'syndicat', 'documents', 'decidedBy'])
        );
    }

    public function documentUrl(DriverApplication $application, int $docId): JsonResponse
    {
        // Les documents restent privés : seul un lien signé temporaire autorise leur consultation.
        $document = $application->documents()->findOrFail($docId);
        $url = URL::temporarySignedRoute(
            'admin.applications.documents.download',
            now()->addMinutes(10),
            ['application' => $application->id, 'document' => $document->id]
        );

        return ApiResponse::success(['url' => $url, 'expires_at' => now()->addMinutes(10)]);
    }

    public function download(DriverApplication $application, int $document): mixed
    {
        abort_unless($document = $application->documents()->find($document), 404);

        $contents = $this->documents->contents($document);
        abort_if($contents === null, 404);

        return response($contents, 200, [
            'Content-Type' => $document->mime_type,
            'Content-Disposition' => 'inline',
        ]);
    }

    public function accept(Request $request, DriverApplication $application): JsonResponse
    {
        abort_unless(in_array($application->status, ['submitted', 'under_review'], true), 422, 'Cette candidature ne peut pas être acceptée.');

        // L'approbation, le profil conducteur et le véhicule doivent être enregistrés ensemble.
        $result = DB::transaction(function () use ($application, $request) {
            $application->update([
                'status' => 'accepted',
                'decided_by' => $request->user()->id,
                'decided_at' => now(),
                'rejection_reason' => null,
            ]);

            $driver = Driver::updateOrCreate(
                ['user_id' => $application->user_id],
                [
                    'syndicat_id' => $application->syndicat_id,
                    'status' => 'approved',
                    'available' => false,
                ]
            );

            Vehicle::updateOrCreate(
                ['driver_id' => $driver->id],
                [
                    'brand' => $application->vehicle_brand,
                    'model' => $application->vehicle_model,
                    'color' => $application->vehicle_color,
                    'plate' => $application->vehicle_plate,
                ]
            );

            return $application;
        });

        event(new DriverApproved($result));

        return ApiResponse::success(
            $result->load(['user.region', 'syndicat', 'documents']),
            'Candidature acceptée.'
        );
    }

    public function reject(Request $request, DriverApplication $application): JsonResponse
    {
        $data = $request->validate([
            'reason' => ['required', 'string', 'min:10', 'max:1000'],
        ]);
        abort_unless(in_array($application->status, ['submitted', 'under_review'], true), 422, 'Cette candidature ne peut pas être rejetée.');

        $application->update([
            'status' => 'rejected',
            'rejection_reason' => $data['reason'],
            'decided_by' => $request->user()->id,
            'decided_at' => now(),
        ]);

        event(new DriverRejected($application));

        return ApiResponse::success(
            $application->load(['user.region', 'syndicat', 'documents']),
            'Candidature rejetée.'
        );
    }

    public function history(): JsonResponse
    {
        $history = DriverApplication::query()
            ->whereIn('status', ['accepted', 'rejected'])
            ->with(['user.region', 'syndicat', 'decidedBy'])
            ->latest('decided_at')
            ->paginate(20);

        return ApiResponse::success($history);
    }
}
