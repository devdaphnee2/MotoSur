<?php

use App\Http\Controllers\Api\Admin\AdminAccountController;
use App\Http\Controllers\Api\Admin\AuditLogController;
use App\Http\Controllers\Api\Admin\RoleController;
use Illuminate\Support\Facades\Route;

Route::prefix('admin')->middleware([
    'auth:sanctum',
    'role:super_admin',
])->group(function () {
    Route::get('admins', [AdminAccountController::class, 'index'])->middleware('permission:admins.manage');
    Route::post('admins', [AdminAccountController::class, 'store'])->middleware('permission:admins.manage');
    Route::put('admins/{admin}', [AdminAccountController::class, 'update'])->middleware('permission:admins.manage');
    Route::patch('admins/{admin}/status', [AdminAccountController::class, 'updateStatus'])->middleware('permission:admins.manage');
    Route::delete('admins/{admin}', [AdminAccountController::class, 'destroy'])->middleware('permission:admins.manage');

    Route::get('roles', [RoleController::class, 'roles'])->middleware('permission:roles.manage');
    Route::get('roles/{role}/permissions', [RoleController::class, 'rolePermissions'])->middleware('permission:roles.manage');
    Route::put('roles/{role}/permissions', [RoleController::class, 'updatePermissions'])->middleware('permission:roles.manage');
    Route::get('permissions', [RoleController::class, 'permissions'])->middleware('permission:roles.manage');

    Route::get('audit-logs', [AuditLogController::class, 'index'])->middleware('permission:audit.view');
});
