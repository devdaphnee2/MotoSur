<?php

use App\Http\Controllers\Api\SyndicatController;
use Illuminate\Support\Facades\Route;

// PUBLIC : les syndicats d'une région (liste déroulante du formulaire conducteur).
Route::get('regions/{region}/syndicats', [SyndicatController::class, 'byRegion']);
