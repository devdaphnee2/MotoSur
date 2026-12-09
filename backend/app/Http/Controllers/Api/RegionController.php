<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Region;
use OpenApi\Attributes as OA;

class RegionController extends Controller
{
    #[OA\Get(path: '/api/regions', summary: 'Liste des dix régions', tags: ['Authentification'])]
    #[OA\Response(response: 200, description: 'Liste des régions')]
    public function index()
    {
        return ApiResponse::success(Region::orderBy('name')->get(['id', 'name', 'code']));
    }
}
