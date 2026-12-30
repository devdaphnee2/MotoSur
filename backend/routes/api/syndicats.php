<?php

use App\Http\Controllers\Api\Admin\SyndicatAdminController;
use App\Http\Controllers\Api\SyndicatController;
use Illuminate\Support\Facades\Route;
use App\Models\Syndicat;

// PUBLIC : les syndicats d'une région (liste déroulante du formulaire conducteur).
Route::get('regions/{region}/syndicats', [SyndicatController::class, 'byRegion']);

// ADMINISTRATION : connexion obligatoire, puis contrôle par SyndicatPolicy.
Route::prefix('admin')->middleware('auth:sanctum')->group(function () {
    // Consultation : administrateur et super administrateur.
    Route::get('syndicats', [SyndicatAdminController::class, 'index'])
        ->can('view', Syndicat::class);
    Route::get('syndicats/{syndicat}', [SyndicatAdminController::class, 'show'])
        ->can('view', Syndicat::class);

    // Gestion : super administrateur seulement.
    Route::post('syndicats', [SyndicatAdminController::class, 'store'])
        ->can('manage', Syndicat::class);
    Route::put('syndicats/{syndicat}', [SyndicatAdminController::class, 'update'])
        ->can('manage', Syndicat::class);
    Route::delete('syndicats/{syndicat}', [SyndicatAdminController::class, 'destroy'])
        ->can('manage', Syndicat::class);
    Route::put('syndicats/{syndicat}/president', [SyndicatAdminController::class, 'assignPresident'])
        ->can('manage', Syndicat::class);
});
