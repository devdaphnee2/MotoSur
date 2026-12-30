<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\AssignPresidentRequest;
use App\Http\Requests\SyndicatRequest;
use App\Http\Resources\SyndicatAdminResource;
use App\Services\AuditService;
use Illuminate\Http\Request;
use App\Http\Responses\ApiResponse;
use App\Models\Syndicat;
use Illuminate\Http\JsonResponse;
use OpenApi\Attributes as OA;

/** Gestion des syndicats par l'administration. Les permissions sont posées sur les routes. */
class SyndicatAdminController extends Controller
{
    /** Relations chargées avec chaque syndicat. */
    private const RELATIONS = ['region', 'president'];
    public function __construct(private AuditService $audit) {}

    #[OA\Get(path: '/api/admin/syndicats', summary: 'Lister les syndicats (administration)', tags: ['Syndicats'], security: [['sanctum' => []]])]
    #[OA\Response(response: 200, description: 'Liste des syndicats avec leur président')]
    #[OA\Response(response: 403, description: 'Permission syndicats.view manquante')]
    public function index(): JsonResponse
    {
        $syndicats = Syndicat::with(self::RELATIONS)->orderBy('name')->get();

        return ApiResponse::success(SyndicatAdminResource::collection($syndicats)->resolve());
    }

    #[OA\Get(path: '/api/admin/syndicats/{id}', summary: "Détail d'un syndicat", tags: ['Syndicats'], security: [['sanctum' => []]])]
    #[OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer'), example: 1)]
    #[OA\Response(response: 200, description: 'Syndicat')]
    #[OA\Response(response: 401, description: 'Non connecté')]
    #[OA\Response(response: 403, description: 'Permission syndicats.view manquante')]
    #[OA\Response(response: 404, description: 'Syndicat introuvable')]
    public function show(Syndicat $syndicat): JsonResponse
    {
        return $this->respond($syndicat);
    }

    #[OA\Post(path: '/api/admin/syndicats', summary: 'Créer un syndicat (super administrateur)', tags: ['Syndicats'], security: [['sanctum' => []]])]
    #[OA\RequestBody(required: true, content: new OA\JsonContent(required: ['name', 'region_id'], properties: [
        new OA\Property(property: 'name', type: 'string', example: 'Syndicat des moto-taxis - Littoral'),
        new OA\Property(property: 'region_id', type: 'integer', example: 5),
    ]))]
    #[OA\Response(response: 201, description: 'Syndicat créé')]
    #[OA\Response(response: 401, description: 'Non connecté')]
    #[OA\Response(response: 403, description: 'Permission syndicats.manage manquante')]
    #[OA\Response(response: 422, description: 'Données invalides ou région déjà pourvue')]
    public function store(SyndicatRequest $request): JsonResponse
    {
        $syndicat = Syndicat::create($request->validated());
        $this->audit->log($request->user(), 'syndicat.created', $syndicat, $request->validated(), $request);

        return $this->respond($syndicat, 'Syndicat créé.', 201);
    }

    #[OA\Put(path: '/api/admin/syndicats/{id}', summary: 'Modifier un syndicat (super administrateur)', tags: ['Syndicats'], security: [['sanctum' => []]])]
    #[OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer'), example: 1)]
    #[OA\RequestBody(required: true, content: new OA\JsonContent(required: ['name', 'region_id'], properties: [
        new OA\Property(property: 'name', type: 'string', example: 'Nouveau nom'),
        new OA\Property(property: 'region_id', type: 'integer', example: 1),
    ]))]
    #[OA\Response(response: 200, description: 'Syndicat modifié')]
    #[OA\Response(response: 401, description: 'Non connecté')]
    #[OA\Response(response: 403, description: 'Permission syndicats.manage manquante')]
    #[OA\Response(response: 404, description: 'Syndicat introuvable')]
    #[OA\Response(response: 422, description: 'Données invalides, ou changement de région avec un président')]
    public function update(SyndicatRequest $request, Syndicat $syndicat): JsonResponse
    {
        $syndicat->update($request->validated());
        $this->audit->log($request->user(), 'syndicat.updated', $syndicat, $request->validated(), $request);

        return $this->respond($syndicat, 'Syndicat modifié.');
    }

    #[OA\Delete(path: '/api/admin/syndicats/{id}', summary: 'Supprimer un syndicat (super administrateur)', tags: ['Syndicats'], security: [['sanctum' => []]])]
    #[OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer'), example: 1)]
    #[OA\Response(response: 200, description: 'Syndicat supprimé')]
    #[OA\Response(response: 401, description: 'Non connecté')]
    #[OA\Response(response: 403, description: 'Permission syndicats.manage manquante')]
    #[OA\Response(response: 404, description: 'Syndicat introuvable')]
    public function destroy(Request $request,Syndicat $syndicat): JsonResponse
    {
        $syndicat->delete();
        $this->audit->log($request->user(), 'syndicat.deleted', $syndicat, [
            'name' => $syndicat->name,
            'region_id' => $syndicat->region_id,
        ], $request);

        return ApiResponse::success(null, 'Syndicat supprimé.');
    }

    #[OA\Put(path: '/api/admin/syndicats/{id}/president', summary: 'Désigner ou retirer le président (super administrateur)', tags: ['Syndicats'], security: [['sanctum' => []]])]
    #[OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer'), example: 1)]
    #[OA\RequestBody(required: true, description: 'user_id = null pour retirer le président', content: new OA\JsonContent(required: ['user_id'], properties: [
        new OA\Property(property: 'user_id', type: 'integer', nullable: true, example: 12),
    ]))]
    #[OA\Response(response: 200, description: 'Président désigné ou retiré')]
    #[OA\Response(response: 401, description: 'Non connecté')]
    #[OA\Response(response: 403, description: 'Permission syndicats.manage manquante')]
    #[OA\Response(response: 404, description: 'Syndicat introuvable')]
    #[OA\Response(response: 422, description: "Non conducteur, autre région, ou déjà président ailleurs")]
    public function assignPresident(AssignPresidentRequest $request, Syndicat $syndicat): JsonResponse
    {
        $previousId = $syndicat->president_user_id;
        $userId = $request->validated('user_id');
        $syndicat->update(['president_user_id' => $userId]);

        $this->audit->log(
            $request->user(),
            $userId === null ? 'syndicat.president_removed' : 'syndicat.president_assigned',
            $syndicat,
            ['previous_user_id' => $previousId, 'user_id' => $userId],
            $request
        );

        return $this->respond(
            $syndicat,
            $userId === null ? 'Président retiré.' : 'Président désigné.'
        );
    }

    /** Renvoie un syndicat avec sa région et son président, dans l'enveloppe JSON. */
    private function respond(Syndicat $syndicat, string $message = 'OK', int $status = 200): JsonResponse
    {
        return ApiResponse::success(
            SyndicatAdminResource::make($syndicat->load(self::RELATIONS))->resolve(),
            $message,
            $status
        );
    }
}
