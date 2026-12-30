<?php

use App\Http\Controllers\Api\ComplaintController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/complaints', [ComplaintController::class, 'store']);
    Route::get('/complaints/mine', [ComplaintController::class, 'mine']);
    Route::get('/complaints/{complaint}', [ComplaintController::class, 'showMine']);
});

Route::prefix('admin/complaints')->middleware(['auth:sanctum', 'permission:complaints.view'])->group(function () {
    Route::get('/', [ComplaintController::class, 'index']);
    Route::patch('/{complaint}/status', [ComplaintController::class, 'updateStatus'])
        ->middleware('permission:complaints.handle');
});
