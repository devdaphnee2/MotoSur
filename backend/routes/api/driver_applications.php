<?php

use App\Http\Controllers\Api\Admin\ApplicationReviewController;
use App\Http\Controllers\Api\DriverApplicationController;
use Illuminate\Support\Facades\Route;

Route::prefix('driver/application')->middleware('auth:sanctum')->group(function () {
    Route::get('/', [DriverApplicationController::class, 'show']);
    Route::put('/', [DriverApplicationController::class, 'update']);
    Route::post('documents', [DriverApplicationController::class, 'uploadDocument']);
    Route::delete('documents/{document}', [DriverApplicationController::class, 'deleteDocument']);
    Route::post('submit', [DriverApplicationController::class, 'submit']);
});

Route::prefix('admin/applications')->middleware('auth:sanctum')->group(function () {
    Route::get('/', [ApplicationReviewController::class, 'index'])
        ->middleware('permission:applications.view');
    Route::get('history', [ApplicationReviewController::class, 'history'])
        ->middleware('permission:applications.view');
    Route::get('{application}', [ApplicationReviewController::class, 'show'])
        ->middleware('permission:applications.view');
    Route::get('{application}/documents/{docId}/url', [ApplicationReviewController::class, 'documentUrl'])
        ->middleware('permission:applications.view_documents');
    Route::get('{application}/documents/{document}/download', [ApplicationReviewController::class, 'download'])
        ->name('admin.applications.documents.download')
        ->middleware(['signed', 'permission:applications.view_documents']);
    Route::post('{application}/accept', [ApplicationReviewController::class, 'accept'])
        ->middleware('permission:applications.decide');
    Route::post('{application}/reject', [ApplicationReviewController::class, 'reject'])
        ->middleware('permission:applications.decide');
});
