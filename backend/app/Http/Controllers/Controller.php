<?php

namespace App\Http\Controllers;
use OpenApi\Attributes as OA;

#[OA\Info(title: 'API MotoSûr', version: '1.0.0', description: 'API REST de la plateforme MotoSûr')]
#[OA\SecurityScheme(securityScheme: 'sanctum', type: 'http', scheme: 'bearer')]
abstract class Controller
{
    //
}
