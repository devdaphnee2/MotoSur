<?php

namespace Tests\Feature;

use App\Models\Complaint;
use App\Models\Region;
use App\Models\User;
use Database\Seeders\RegionSeeder;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ComplaintTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class]);
    }

    private function userWithRole(string $role): User
    {
        $user = User::factory()->create(['region_id' => Region::first()->id]);
        $user->assignRole($role);
        return $user;
    }

    public function test_user_can_submit_and_track_own_complaint(): void
    {
        $client = $this->userWithRole('client');
        $driver = $this->userWithRole('driver');
        Sanctum::actingAs($client);

        $response = $this->postJson('/api/complaints', [
            'reported_user_id' => $driver->id,
            'ride_id' => 12,
            'category' => 'safety',
            'description' => 'Le conducteur roulait dangereusement pendant le trajet.',
        ])->assertCreated()
            ->assertJsonPath('data.status', 'open')
            ->assertJsonCount(1, 'data.events');

        $complaintId = $response->json('data.id');
        $this->getJson('/api/complaints/mine')
            ->assertOk()
            ->assertJsonCount(1, 'data.data');

        $this->getJson("/api/complaints/{$complaintId}")
            ->assertOk()
            ->assertJsonPath('data.id', $complaintId);
    }

    public function test_user_cannot_submit_complaint_against_self(): void
    {
        $user = $this->userWithRole('client');
        Sanctum::actingAs($user);

        $this->postJson('/api/complaints', [
            'reported_user_id' => $user->id,
            'category' => 'other',
            'description' => 'Un récit suffisamment long pour passer la validation.',
        ])->assertUnprocessable();
    }

    public function test_only_reporter_or_authorized_admin_can_view_complaint(): void
    {
        $reporter = $this->userWithRole('client');
        $reported = $this->userWithRole('driver');
        $other = $this->userWithRole('client');
        $complaint = Complaint::create([
            'reporter_id' => $reporter->id,
            'reported_user_id' => $reported->id,
            'category' => 'other',
            'description' => 'Une description suffisante pour ce signalement.',
        ]);
        Sanctum::actingAs($other);

        $this->getJson("/api/complaints/{$complaint->id}")
            ->assertNotFound();
        $this->getJson('/api/admin/complaints')
            ->assertForbidden();
    }

    public function test_admin_status_changes_are_validated_and_traced(): void
    {
        $reporter = $this->userWithRole('client');
        $reported = $this->userWithRole('driver');
        $admin = $this->userWithRole('admin');
        $complaint = Complaint::create([
            'reporter_id' => $reporter->id,
            'reported_user_id' => $reported->id,
            'category' => 'service_quality',
            'description' => 'Le service rendu ne correspondait pas à ce qui était annoncé.',
        ]);
        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/complaints/{$complaint->id}/status", [
            'status' => 'resolved',
        ])->assertUnprocessable();

        $this->patchJson("/api/admin/complaints/{$complaint->id}/status", [
            'status' => 'in_review',
            'note' => 'Examen commencé.',
        ])->assertOk()
            ->assertJsonPath('data.status', 'in_review');

        $this->patchJson("/api/admin/complaints/{$complaint->id}/status", [
            'status' => 'resolved',
            'resolution' => 'Le signalement a été examiné et les mesures nécessaires ont été prises.',
        ])->assertOk()
            ->assertJsonPath('data.status', 'resolved')
            ->assertJsonCount(2, 'data.events');

        $this->assertDatabaseHas('audit_logs', [
            'action' => 'complaint.status_changed',
            'user_id' => $admin->id,
        ]);
        $this->assertDatabaseCount('complaint_events', 2);
    }

    public function test_terminal_complaint_cannot_be_reopened(): void
    {
        $reporter = $this->userWithRole('client');
        $reported = $this->userWithRole('driver');
        $admin = $this->userWithRole('admin');
        $complaint = Complaint::create([
            'reporter_id' => $reporter->id,
            'reported_user_id' => $reported->id,
            'category' => 'other',
            'description' => 'Une plainte qui a déjà reçu une décision définitive.',
            'status' => 'resolved',
            'resolution' => 'Examen terminé.',
            'resolved_by' => $admin->id,
            'resolved_at' => now(),
        ]);
        Sanctum::actingAs($admin);

        $this->patchJson("/api/admin/complaints/{$complaint->id}/status", [
            'status' => 'in_review',
        ])->assertUnprocessable();
    }
}
