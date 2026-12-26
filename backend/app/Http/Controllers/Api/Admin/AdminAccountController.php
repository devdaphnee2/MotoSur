<?php

namespace App\Http\Controllers\Api\Admin;

use App\Enums\UserStatus;
use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\User;
use App\Services\AuditService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AdminAccountController extends Controller
{
    public function __construct(private AuditService $audit) {}

    public function index(): JsonResponse
    {
        $admins = User::query()
            ->whereHas('roles', fn ($query) => $query->whereIn('name', ['admin', 'super_admin']))
            ->with('roles')
            ->orderBy('last_name')
            ->get()
            ->map(fn (User $user) => $this->serializeUser($user));

        return ApiResponse::success($admins);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'first_name' => ['required', 'string', 'max:100'],
            'last_name' => ['required', 'string', 'max:100'],
            'phone' => ['required', 'string', 'max:20', 'unique:users,phone'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'region_id' => ['nullable', 'integer', 'exists:regions,id'],
            'roles' => ['required', 'array', 'min:1'],
            'roles.*' => ['required', Rule::in(['admin', 'super_admin'])],
        ]);

        $user = User::create([
            'first_name' => $data['first_name'],
            'last_name' => $data['last_name'],
            'phone' => User::normalizePhone($data['phone']),
            'email' => strtolower($data['email']),
            'password' => $data['password'],
            'region_id' => $data['region_id'] ?? null,
            'status' => UserStatus::Active,
            'phone_verified_at' => now(),
        ]);
        $user->syncRoles($data['roles']);

        $this->audit->log($request->user(), 'admin.created', $user, [
            'roles' => $data['roles'],
        ], $request);

        return ApiResponse::success(
            $this->serializeUser($user->load('roles')),
            'Compte administrateur créé.',
            201
        );
    }

    public function update(Request $request, User $admin): JsonResponse
    {
        $this->ensureAdminAccount($admin);

        // Les champs sont validés séparément afin de permettre une modification partielle.
        $data = $request->validate([
            'first_name' => ['sometimes', 'required', 'string', 'max:100'],
            'last_name' => ['sometimes', 'required', 'string', 'max:100'],
            'phone' => ['sometimes', 'required', 'string', 'max:20', Rule::unique('users', 'phone')->ignore($admin->id)],
            'email' => ['sometimes', 'required', 'email', 'max:255', Rule::unique('users', 'email')->ignore($admin->id)],
            'password' => ['sometimes', 'required', 'string', 'min:8', 'confirmed'],
            'region_id' => ['sometimes', 'nullable', 'integer', 'exists:regions,id'],
            'roles' => ['sometimes', 'array', 'min:1'],
            'roles.*' => ['sometimes', Rule::in(['admin', 'super_admin'])],
        ]);

        $fillable = ['first_name', 'last_name', 'region_id'];
        foreach ($fillable as $field) {
            if (array_key_exists($field, $data)) {
                $admin->$field = $data[$field];
            }
        }
        if (array_key_exists('phone', $data)) {
            $admin->phone = User::normalizePhone($data['phone']);
        }
        if (array_key_exists('email', $data)) {
            $admin->email = strtolower($data['email']);
        }
        if (array_key_exists('password', $data)) {
            $admin->password = $data['password'];
        }

        if (array_key_exists('roles', $data) && $this->isLastSuperAdmin($admin) && ! in_array('super_admin', $data['roles'], true)) {
            return ApiResponse::error('Le dernier super administrateur ne peut pas être rétrogradé.', 422);
        }

        $admin->save();
        if (array_key_exists('roles', $data)) {
            $admin->syncRoles($data['roles']);
        }

        $this->audit->log($request->user(), 'admin.updated', $admin, $data, $request);

        return ApiResponse::success(
            $this->serializeUser($admin->load('roles')),
            'Compte administrateur modifié.'
        );
    }

    public function updateStatus(Request $request, User $admin): JsonResponse
    {
        $this->ensureAdminAccount($admin);

        // Suspension seulement sur les statuts autorisés par le système.
        $data = $request->validate([
            'status' => ['required', Rule::in([UserStatus::Active->value, UserStatus::Suspended->value])],
        ]);

        if ($this->isLastSuperAdmin($admin) && $data['status'] === UserStatus::Suspended->value) {
            return ApiResponse::error('Le dernier super administrateur ne peut pas être suspendu.', 422);
        }

        $admin->status = $data['status'];
        $admin->save();

        $this->audit->log($request->user(), 'admin.status_changed', $admin, [
            'status' => $data['status'],
        ], $request);

        return ApiResponse::success(
            $this->serializeUser($admin->load('roles')),
            'Statut modifié.'
        );
    }

    public function destroy(Request $request, User $admin): JsonResponse
    {
        $this->ensureAdminAccount($admin);

        // Cette garde évite qu'une suppression accidentelle ferme toute la gestion du système.
        if ($this->isLastSuperAdmin($admin)) {
            return ApiResponse::error('Le dernier super administrateur ne peut pas être supprimé.', 422);
        }

        $snapshot = $this->serializeUser($admin->load('roles'));
        $admin->tokens()->delete();
        $admin->delete();

        $this->audit->log($request->user(), 'admin.deleted', null, [
            'admin' => $snapshot,
        ], $request);

        return ApiResponse::success(null, 'Compte administrateur supprimé.');
    }

    private function ensureAdminAccount(User $user): void
    {
        abort_unless(
            $user->hasAnyRole(['admin', 'super_admin']),
            404,
            'Compte administrateur introuvable.'
        );
    }

    private function isLastSuperAdmin(User $admin): bool
    {
        if (! $admin->hasRole('super_admin')) {
            return false;
        }

        return User::role('super_admin')->count() <= 1;
    }

    private function serializeUser(User $user): array
    {
        return [
            'id' => $user->id,
            'first_name' => $user->first_name,
            'last_name' => $user->last_name,
            'phone' => $user->phone,
            'email' => $user->email,
            'status' => $user->status->value,
            'region_id' => $user->region_id,
            'roles' => $user->getRoleNames()->values(),
            'permissions' => $user->getAllPermissions()->pluck('name')->values(),
        ];
    }
}
