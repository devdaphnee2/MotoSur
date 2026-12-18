<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\SyndicatResource;
use App\Http\Responses\ApiResponse;
use App\Models\Region;
use App\Models\Syndicat;
use OpenApi\Attributes as OA;

class SyndicatController extends Controller
{
    #[OA\Get(path: '/api/regions/{id}/syndicats', summary: "Syndicats d'une région", tags: ['Syndicats'])]
    #[OA\Parameter(name: 'id', in: 'path', required: true, schema: new OA\Schema(type: 'integer'))]
    #[OA\Response(response: 200, description: 'Liste des syndicats de la région')]
    #[OA\Response(response: 404, description: 'Région introuvable')]
    public function byRegion(Region $region)
    {
        // "Region $region" : Laravel retrouve la région à partir de l'id dans
        // l'URL, et renvoie tout seul une erreur 404 si elle n'existe pas.
        $syndicats = Syndicat::where('region_id', $region->id)
            ->orderBy('name')
            ->get();

        return ApiResponse::success(SyndicatResource::collection($syndicats)->resolve());
    }
}
