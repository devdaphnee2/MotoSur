<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\User;
use Database\Seeders\RegionSeeder;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Spatie\Permission\Models\Role;
use Tests\TestCase;

class AdminRbacTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class]);
    }

    private function superAdmin(): User
    {
        $user = User::factory()->create([
            'email' => 'super@motosur.test',
        ]);
        $user->assignRole('super_admin');

        return $user;
    }

    private function adminUser(): User
    {
        $user = User::factory()->create([
            'email' => 'admin@motosur.test',
        ]);
        $user->assignRole('admin');

        return $user;
    }

    public function test_admin_cannot_access_administration_routes(): void
    {
        Sanctum::actingAs($this->adminUser());

        $this->getJson('/api/admin/admins')->assertForbidden();
    }

    public function test_super_admin_can_create_update_status_and_delete_admin(): void
    {
        $superAdmin = $this->superAdmin();
        Sanctum::actingAs($superAdmin);

        $create = $this->postJson('/api/admin/admins', [
            'first_name' => 'Nadia',
            'last_name' => 'Tchoumi',
            'phone' => '655000888',
            'email' => 'nadia@motosur.test',
            'password' => 'Password123!',
            'password_confirmation' => 'Password123!',
            'roles' => ['admin'],
        ]);

        $create->assertCreated()
            ->assertJsonPath('data.email', 'nadia@motosur.test')
            ->assertJsonPath('data.roles.0', 'admin');

        $admin = User::where('email', 'nadia@motosur.test')->firstOrFail();

        $this->patchJson("/api/admin/admins/{$admin->id}/status", [
            'status' => 'suspended',
        ])->assertOk()->assertJsonPath('data.status', 'suspended');

        $this->deleteJson("/api/admin/admins/{$admin->id}")
            ->assertOk();

        $this->assertDatabaseMissing('users', ['id' => $admin->id]);
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'admin.deleted',
            'user_id' => $superAdmin->id,
        ]);
    }

    public function test_last_super_admin_cannot_be_suspended_demoted_or_deleted(): void
    {
        $superAdmin = $this->superAdmin();
        Sanctum::actingAs($superAdmin);

        $this->patchJson("/api/admin/admins/{$superAdmin->id}/status", [
            'status' => 'suspended',
        ])->assertUnprocessable();

        $this->putJson("/api/admin/admins/{$superAdmin->id}", [
            'roles' => ['admin'],
        ])->assertUnprocessable();

        $this->deleteJson("/api/admin/admins/{$superAdmin->id}")
            ->assertUnprocessable();

        $this->assertDatabaseHas('users', ['id' => $superAdmin->id]);
    }

    public function test_super_admin_can_manage_roles_permissions_and_audit_logs(): void
    {
        $superAdmin = $this->superAdmin();
        Sanctum::actingAs($superAdmin);

        $this->getJson('/api/admin/roles')->assertOk();
        $this->getJson('/api/admin/permissions')->assertOk();

        $adminRole = Role::findByName('admin', 'web');
        $roleUpdate = $this->putJson("/api/admin/roles/{$adminRole->id}/permissions", [
            'permissions' => ['rides.view', 'clients.view'],
        ]);
        $roleUpdate->assertOk()
            ->assertJsonPath('data.permissions.0', 'rides.view');

        $this->getJson("/api/admin/roles/{$adminRole->id}/permissions")
            ->assertOk()
            ->assertJsonPath('data.name', 'admin');

        $this->getJson('/api/admin/audit-logs')->assertOk();
        $this->assertInstanceOf(AuditLog::class, AuditLog::first());
    }

    public function test_action_is_recorded_in_audit_log(): void
    {
        $superAdmin = $this->superAdmin();
        Sanctum::actingAs($superAdmin);

        $this->postJson('/api/admin/admins', [
            'first_name' => 'Audit',
            'last_name' => 'User',
            'phone' => '655000999',
            'email' => 'audit@motosur.test',
            'password' => 'Password123!',
            'password_confirmation' => 'Password123!',
            'roles' => ['admin'],
        ])->assertCreated();

        $this->assertDatabaseHas('audit_logs', [
            'action' => 'admin.created',
            'user_id' => $superAdmin->id,
        ]);
    }
}
