<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use OpenApi\Attributes as OA;

class HealthController extends Controller
{
    #[OA\Get(path: '/api/health', summary: "Vérifie que l'API répond", tags: ['Système'])]
    #[OA\Response(response: 200, description: 'API disponible')]
    public function __invoke()
    {
        return ApiResponse::success(['status' => 'ok', 'time' => now()->toIso8601String()], 'API MotoSûr disponible');
    }
}
