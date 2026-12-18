<?php


use App\Http\Controllers\Api\Admin\SyndicatAdminController;
use App\Http\Controllers\Api\SyndicatController;
use Illuminate\Support\Facades\Route;

// PUBLIC : les syndicats d'une région (liste déroulante du formulaire conducteur).
Route::get('regions/{region}/syndicats', [SyndicatController::class, 'byRegion']);

// ADMINISTRATION : il faut être connecté (auth:sanctum), PUIS avoir la permission.
// Les permissions sont contrôlées ICI, côté serveur : l'interface web ne fait
// que cacher les boutons.
Route::prefix('admin')->middleware('auth:sanctum')->group(function () {
    // Consultation : administrateur et super administrateur.
    Route::get('syndicats', [SyndicatAdminController::class, 'index'])
        ->middleware('permission:syndicats.view');
    Route::get('syndicats/{syndicat}', [SyndicatAdminController::class, 'show'])
        ->middleware('permission:syndicats.view');

    // Gestion : super administrateur seulement.
    Route::post('syndicats', [SyndicatAdminController::class, 'store'])
        ->middleware('permission:syndicats.manage');
    Route::put('syndicats/{syndicat}', [SyndicatAdminController::class, 'update'])
        ->middleware('permission:syndicats.manage');
    Route::delete('syndicats/{syndicat}', [SyndicatAdminController::class, 'destroy'])
        ->middleware('permission:syndicats.manage');
    Route::put('syndicats/{syndicat}/president', [SyndicatAdminController::class, 'assignPresident'])
        ->middleware('permission:syndicats.manage');
});
