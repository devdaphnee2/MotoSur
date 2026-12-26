<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Validation\ValidationException;
use Illuminate\Http\Request;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use App\Http\Responses\ApiResponse;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Spatie\Permission\Exceptions\UnauthorizedException as PermissionUnauthorizedException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        //
        $middleware->alias([
        'role' => \Spatie\Permission\Middleware\RoleMiddleware::class,
        'permission' => \Spatie\Permission\Middleware\PermissionMiddleware::class,
        'role_or_permission' => \Spatie\Permission\Middleware\RoleOrPermissionMiddleware::class,
        'driver.approved' => \App\Http\Middleware\EnsureDriverApproved::class,
       ]);
    })
    ->withExceptions(function (Exceptions $exceptions) {
    $exceptions->shouldRenderJsonWhen(fn (Request $r, Throwable $e) => $r->is('api/*') || $r->expectsJson());

    $exceptions->render(fn (ValidationException $e, Request $r) =>
        $r->is('api/*') ? ApiResponse::error('Données invalides.', 422, $e->errors()) : null);
    $exceptions->render(fn (AuthenticationException $e, Request $r) =>
        $r->is('api/*') ? ApiResponse::error('Non authentifié.', 401) : null);
    $exceptions->render(fn (AuthorizationException $e, Request $r) =>
        $r->is('api/*') ? ApiResponse::error('Accès refusé.', 403) : null);
    $exceptions->render(fn (NotFoundHttpException $e, Request $r) =>
        $r->is('api/*') ? ApiResponse::error('Ressource introuvable.', 404) : null);
    $exceptions->render(fn (PermissionUnauthorizedException $e, Request $r) =>
    $r->is('api/*') ? ApiResponse::error('Accès refusé.', 403) : null);
    $exceptions->render(fn (ThrottleRequestsException $e, Request $r) =>
         $r->is('api/*') ? ApiResponse::error('Trop de requêtes. Réessayez plus tard.', 429, ['code' => 'THROTTLED']) : null);
})->create();
