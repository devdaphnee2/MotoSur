<?php

use App\Http\Controllers\Api\DriverLocationController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'driver.approved'])->group(function () {
    Route::put('/driver/location', [DriverLocationController::class, 'update']);
    Route::patch('/driver/availability', [DriverLocationController::class, 'setAvailability']);
});

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/drivers/nearby', [DriverLocationController::class, 'nearby']);
    Route::post('/routes/estimate', [DriverLocationController::class, 'estimate']);

    Route::middleware('role:admin|super_admin')->group(function () {
        Route::get('/admin/drivers/{driver}/locations/history', [DriverLocationController::class, 'history']);
    });
});
