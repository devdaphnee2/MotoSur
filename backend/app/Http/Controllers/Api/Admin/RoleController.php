<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Services\AuditService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Spatie\Permission\Models\Permission;
use Spatie\Permission\Models\Role;

class RoleController extends Controller
{
    public function __construct(private AuditService $audit) {}

    public function roles(): JsonResponse
    {
        $roles = Role::query()
            ->whereIn('name', ['admin', 'super_admin'])
            ->with('permissions')
            ->orderBy('name')
            ->get()
            ->map(fn (Role $role) => [
                'id' => $role->id,
                'name' => $role->name,
                'permissions' => $role->permissions->pluck('name')->values(),
            ]);

        return ApiResponse::success($roles);
    }

    public function permissions(): JsonResponse
    {
        $permissions = Permission::query()
            ->orderBy('name')
            ->pluck('name');

        return ApiResponse::success($permissions);
    }

    public function rolePermissions(Role $role): JsonResponse
    {
        abort_unless(in_array($role->name, ['admin', 'super_admin'], true), 404);

        return ApiResponse::success([
            'id' => $role->id,
            'name' => $role->name,
            'permissions' => $role->permissions()->pluck('name')->values(),
        ]);
    }

    public function updatePermissions(Request $request, Role $role): JsonResponse
    {
        abort_unless(in_array($role->name, ['admin', 'super_admin'], true), 404);

        $data = $request->validate([
            'permissions' => ['required', 'array'],
            'permissions.*' => ['required', 'string', Rule::exists('permissions', 'name')],
        ]);

        $role->syncPermissions($data['permissions']);

        $this->audit->log($request->user(), 'role.permissions_updated', $role, [
            'permissions' => $data['permissions'],
        ], $request);

        return ApiResponse::success([
            'id' => $role->id,
            'name' => $role->name,
            'permissions' => $role->permissions()->pluck('name')->values(),
        ], 'Permissions du rôle mises à jour.');
    }
}
