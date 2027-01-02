<?php

use App\Http\Controllers\Api\PaymentController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/payments', [PaymentController::class, 'store']);
    Route::get('/payments/mine', [PaymentController::class, 'mine']);
    Route::get('/payments/{payment}', [PaymentController::class, 'show']);
    Route::post('/payments/{payment}/confirm', [PaymentController::class, 'confirm']);
    Route::post('/payments/{payment}/cancel', [PaymentController::class, 'cancel']);

    Route::middleware('role:admin|super_admin')->group(function () {
        Route::get('/admin/payments', [PaymentController::class, 'index']);
        Route::post('/admin/payments/{payment}/refund', [PaymentController::class, 'refund']);
    });
});
