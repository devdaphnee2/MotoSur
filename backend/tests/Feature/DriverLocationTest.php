<?php

namespace Tests\Feature;

use App\Models\Driver;
use App\Models\Region;
use App\Models\User;
use Database\Seeders\RegionSeeder;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DriverLocationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class]);
    }

    private function createApprovedDriver(): Driver
    {
        $user = User::factory()->create([
            'region_id' => Region::first()->id,
        ]);
        $user->assignRole('driver');

        return Driver::create([
            'user_id' => $user->id,
            'status' => 'approved',
            'available' => true,
        ]);
    }

    public function test_approved_driver_can_update_location_and_availability(): void
    {
        $driver = $this->createApprovedDriver();
        Sanctum::actingAs($driver->user);

        $this->putJson('/api/driver/location', [
            'latitude' => 4.0511,
            'longitude' => 9.7679,
            'heading' => 90,
            'speed' => 25,
            'accuracy' => 5,
        ])->assertOk()
            ->assertJsonPath('data.latitude', 4.0511);

        $this->patchJson('/api/driver/availability', [
            'available' => false,
        ])->assertOk()
            ->assertJsonPath('data.available', false);

        $this->assertDatabaseCount('driver_locations', 1);
        $this->assertDatabaseCount('driver_location_history', 1);
    }

    public function test_pending_driver_cannot_update_location(): void
    {
        $user = User::factory()->create([
            'region_id' => Region::first()->id,
        ]);
        $user->assignRole('driver');
        Driver::create([
            'user_id' => $user->id,
            'status' => 'pending',
            'available' => false,
        ]);

        Sanctum::actingAs($user);

        $this->putJson('/api/driver/location', [
            'latitude' => 4.0511,
            'longitude' => 9.7679,
        ])->assertForbidden();
    }

    public function test_nearby_drivers_are_filtered_by_distance_and_freshness(): void
    {
        $driver = $this->createApprovedDriver();
        Sanctum::actingAs($driver->user);

        $this->putJson('/api/driver/location', [
            'latitude' => 4.0511,
            'longitude' => 9.7679,
        ])->assertOk();

        $this->getJson('/api/drivers/nearby?latitude=4.052&longitude=9.768&radius=1')
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->getJson('/api/drivers/nearby?latitude=5.5&longitude=10.5&radius=1')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }

    public function test_route_estimation_returns_distance(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->postJson('/api/routes/estimate', [
            'origin_latitude' => 4.0511,
            'origin_longitude' => 9.7679,
            'destination_latitude' => 4.0521,
            'destination_longitude' => 9.7689,
        ])->assertOk()
            ->assertJsonPath('data.method', 'haversine')
            ->assertJsonStructure(['data' => ['distance_km', 'estimated_minutes', 'method']]);
    }

    public function test_admin_can_read_location_history(): void
    {
        $driver = $this->createApprovedDriver();
        Sanctum::actingAs($driver->user);
        $this->putJson('/api/driver/location', [
            'latitude' => 4.0511,
            'longitude' => 9.7679,
        ]);

        $admin = User::factory()->create();
        $admin->assignRole('admin');
        Sanctum::actingAs($admin);

        $this->getJson("/api/admin/drivers/{$driver->id}/locations/history")
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }
}
