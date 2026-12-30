<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\DriverApplication;
use App\Models\Syndicat;
use App\Services\DocumentStorageService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class DriverApplicationController extends Controller
{
    public function __construct(private DocumentStorageService $documents) {}

    public function show(Request $request): JsonResponse
    {
        $application = $request->user()->driverApplication()->with(['syndicat', 'documents'])->first();

        return ApiResponse::success($application ? $this->serialize($application) : null);
    }

    public function update(Request $request): JsonResponse
    {
        // La candidature reste liée au syndicat de la région du conducteur.
        // Cette vérification protège aussi contre une modification directe de l'API.
        $data = $request->validate([
            'syndicat_id' => ['required', 'integer', 'exists:syndicats,id'],
            'vehicle_brand' => ['required', 'string', 'max:100'],
            'vehicle_model' => ['required', 'string', 'max:100'],
            'vehicle_color' => ['required', 'string', 'max:50'],
            'vehicle_plate' => ['required', 'string', 'max:30', 'unique:vehicles,plate'],
        ]);

        $syndicat = Syndicat::findOrFail($data['syndicat_id']);
        abort_unless($syndicat->region_id === $request->user()->region_id, 422, 'Le syndicat doit appartenir à votre région.');

        $application = $request->user()->driverApplication()->firstOrNew();
        // Une décision administrative est définitive : le dossier accepté ne doit plus être modifié.
        abort_if(in_array($application->status, ['accepted'], true), 422, 'Une candidature acceptée ne peut plus être modifiée.');
        $application->fill($data);
        $application->status = 'draft';
        $application->rejection_reason = null;
        $application->decided_by = null;
        $application->decided_at = null;
        $application->submitted_at = null;
        $application->save();

        return ApiResponse::success(
            $this->serialize($application->load(['syndicat', 'documents'])),
            'Dossier conducteur enregistré.'
        );
    }

    public function uploadDocument(Request $request): JsonResponse
    {
        $data = $request->validate([
            'type' => ['required', Rule::in(['cni', 'license', 'registration'])],
            'document' => ['required', 'file', 'mimes:jpg,jpeg,png,pdf', 'max:5120'],
        ]);

        $application = $request->user()->driverApplication()->first();
        if (! $application) {
            $application = DriverApplication::create([
                'user_id' => $request->user()->id,
                'status' => 'draft',
            ]);
        }
        abort_if($application->status === 'accepted', 422, 'Une candidature acceptée ne peut plus être modifiée.');

        $document = $this->documents->store($data['document'], $data['type'], $application->id);

        return ApiResponse::success([
            'id' => $document->id,
            'type' => $document->type,
            'mime_type' => $document->mime_type,
            'size' => $document->size,
        ], 'Document envoyé.', 201);
    }

    public function deleteDocument(Request $request, int $documentId): JsonResponse
    {
        $application = $request->user()->driverApplication()->firstOrFail();
        $document = $application->documents()->findOrFail($documentId);
        abort_if($application->status === 'accepted', 422, 'Une candidature acceptée ne peut plus être modifiée.');

        $this->documents->delete($document);

        return ApiResponse::success(null, 'Document supprimé.');
    }

    public function submit(Request $request): JsonResponse
    {
        $application = $request->user()->driverApplication()->with('documents')->firstOrFail();
        abort_if($application->status === 'accepted', 422, 'Le dossier est déjà accepté.');

        // Toutes ces catégories sont obligatoires avant qu'une candidature puisse être examinée.
        $requiredTypes = ['cni', 'license', 'registration'];
        $types = $application->documents()->pluck('type')->unique()->all();
        $missing = array_values(array_diff($requiredTypes, $types));
        if ($missing !== []) {
            return ApiResponse::error('Documents obligatoires manquants.', 422, ['missing_documents' => $missing]);
        }

        if (! $application->vehicle_brand || ! $application->vehicle_model || ! $application->vehicle_plate) {
            return ApiResponse::error('Les informations du véhicule sont obligatoires.', 422);
        }

        $application->update([
            'status' => 'submitted',
            'submitted_at' => now(),
            'rejection_reason' => null,
            'decided_by' => null,
            'decided_at' => null,
        ]);

        return ApiResponse::success(
            $this->serialize($application->load(['syndicat', 'documents'])),
            'Candidature soumise.'
        );
    }

    private function serialize(DriverApplication $application): array
    {
        return [
            'id' => $application->id,
            'status' => $application->status,
            'syndicat_id' => $application->syndicat_id,
            'vehicle' => [
                'brand' => $application->vehicle_brand,
                'model' => $application->vehicle_model,
                'color' => $application->vehicle_color,
                'plate' => $application->vehicle_plate,
            ],
            'rejection_reason' => $application->rejection_reason,
            'submitted_at' => $application->submitted_at,
            'decided_at' => $application->decided_at,
            'documents' => $application->documents->map(fn ($document) => [
                'id' => $document->id,
                'type' => $document->type,
                'mime_type' => $document->mime_type,
                'size' => $document->size,
            ])->values(),
        ];
    }
}
