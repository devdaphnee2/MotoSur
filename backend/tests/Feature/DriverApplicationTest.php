<?php

namespace Tests\Feature;

use App\Models\Region;
use App\Models\Syndicat;
use App\Models\User;
use Database\Seeders\RegionSeeder;
use Database\Seeders\RolesAndPermissionsSeeder;
use Database\Seeders\SyndicatSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DriverApplicationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class, SyndicatSeeder::class]);
        Storage::fake('local');
    }

    private function createDriver(): User
    {
        $region = Region::first();
        $user = User::factory()->create(['region_id' => $region->id]);
        $user->assignRole('driver');

        return $user;
    }

    private function actingAsAdmin(string $role = 'admin'): User
    {
        $user = User::factory()->create();
        $user->assignRole($role);
        Sanctum::actingAs($user);

        return $user;
    }

    public function test_driver_can_submit_a_complete_application(): void
    {
        // Parcours nominal : informations du véhicule, trois documents, puis soumission.
        $driver = $this->createDriver();
        Sanctum::actingAs($driver);
        $syndicat = Syndicat::where('region_id', $driver->region_id)->firstOrFail();

        $this->putJson('/api/driver/application', [
            'syndicat_id' => $syndicat->id,
            'vehicle_brand' => 'Toyota',
            'vehicle_model' => 'Corolla',
            'vehicle_color' => 'Bleue',
            'vehicle_plate' => 'LT-1234',
        ])->assertOk();

        $this->assertDatabaseHas('driver_applications', [
            'user_id' => $driver->id,
            'status' => 'draft',
            'submitted_at' => null,
        ]);

        foreach (['cni', 'license', 'registration'] as $type) {
            $this->postJson('/api/driver/application/documents', [
                'type' => $type,
                'document' => UploadedFile::fake()->create('document.pdf', 100, 'application/pdf'),
            ])->assertCreated();
        }

        $this->assertDatabaseHas('driver_applications', [
            'user_id' => $driver->id,
            'status' => 'draft',
            'submitted_at' => null,
        ]);

        $this->postJson('/api/driver/application/submit')
            ->assertOk()
            ->assertJsonPath('data.status', 'submitted');

        $this->assertDatabaseCount('driver_documents', 3);
    }

    public function test_submit_requires_all_documents(): void
    {
        $driver = $this->createDriver();
        Sanctum::actingAs($driver);
        $syndicat = Syndicat::where('region_id', $driver->region_id)->firstOrFail();

        $this->putJson('/api/driver/application', [
            'syndicat_id' => $syndicat->id,
            'vehicle_brand' => 'Toyota',
            'vehicle_model' => 'Corolla',
            'vehicle_color' => 'Bleue',
            'vehicle_plate' => 'LT-1234',
        ])->assertOk();

        $this->assertDatabaseHas('driver_applications', [
            'user_id' => $driver->id,
            'status' => 'draft',
        ]);

        $this->postJson('/api/driver/application/submit')
            ->assertUnprocessable()
            ->assertJsonPath('errors.missing_documents.0', 'cni');
    }

    public function test_uploading_first_document_creates_a_draft_application(): void
    {
        $driver = $this->createDriver();
        Sanctum::actingAs($driver);

        $this->postJson('/api/driver/application/documents', [
            'type' => 'cni',
            'document' => UploadedFile::fake()->create('document.pdf', 100, 'application/pdf'),
        ])->assertCreated();

        $this->assertDatabaseHas('driver_applications', [
            'user_id' => $driver->id,
            'status' => 'draft',
            'submitted_at' => null,
        ]);
    }

    public function test_document_rejects_wrong_type_and_oversized_file(): void
    {
        // Garde documentaire : mauvais format et taille supérieure à 5 Mo sont refusés.
        $driver = $this->createDriver();
        Sanctum::actingAs($driver);

        $this->postJson('/api/driver/application/documents', [
            'type' => 'cni',
            'document' => UploadedFile::fake()->create('document.txt', 100, 'text/plain'),
        ])->assertUnprocessable();

        $this->postJson('/api/driver/application/documents', [
            'type' => 'cni',
            'document' => UploadedFile::fake()->create('large.pdf', 6000, 'application/pdf'),
        ])->assertUnprocessable();
    }

    public function test_admin_lists_application_and_can_accept_it(): void
    {
        // Vérifie le relais conducteur -> administration -> création des profils métier.
        $driver = $this->createDriver();
        Sanctum::actingAs($driver);
        $syndicat = Syndicat::where('region_id', $driver->region_id)->firstOrFail();

        $this->putJson('/api/driver/application', [
            'syndicat_id' => $syndicat->id,
            'vehicle_brand' => 'Toyota',
            'vehicle_model' => 'Corolla',
            'vehicle_color' => 'Bleue',
            'vehicle_plate' => 'LT-1234',
        ]);
        foreach (['cni', 'license', 'registration'] as $type) {
            $this->postJson('/api/driver/application/documents', [
                'type' => $type,
                'document' => UploadedFile::fake()->create('document.pdf', 100, 'application/pdf'),
            ]);
        }
        $this->postJson('/api/driver/application/submit');

        $this->actingAsAdmin();
        $application = $driver->fresh()->driverApplication;

        $this->getJson('/api/admin/applications')
            ->assertOk();

        $this->postJson("/api/admin/applications/{$application->id}/accept")
            ->assertOk()
            ->assertJsonPath('data.status', 'accepted');

        $this->assertDatabaseHas('drivers', [
            'user_id' => $driver->id,
            'status' => 'approved',
        ]);
        $this->assertDatabaseHas('vehicles', [
            'plate' => 'LT-1234',
        ]);
    }

    public function test_rejection_requires_a_motivated_reason(): void
    {
        $driver = $this->createDriver();
        Sanctum::actingAs($driver);
        $syndicat = Syndicat::where('region_id', $driver->region_id)->firstOrFail();

        $this->putJson('/api/driver/application', [
            'syndicat_id' => $syndicat->id,
            'vehicle_brand' => 'Toyota',
            'vehicle_model' => 'Corolla',
            'vehicle_color' => 'Bleue',
            'vehicle_plate' => 'LT-1234',
        ]);

        foreach (['cni', 'license', 'registration'] as $type) {
            $this->postJson('/api/driver/application/documents', [
                'type' => $type,
                'document' => UploadedFile::fake()->create('document.pdf', 100, 'application/pdf'),
            ])->assertCreated();
        }
        $this->postJson('/api/driver/application/submit')->assertOk();

        $application = $driver->fresh()->driverApplication;
        $this->actingAsAdmin();

        $this->postJson("/api/admin/applications/{$application->id}/reject", [
            'reason' => 'court',
        ])->assertUnprocessable();

        $this->postJson("/api/admin/applications/{$application->id}/reject", [
            'reason' => 'Documents illisibles ou incomplets.',
        ])->assertOk()
            ->assertJsonPath('data.status', 'rejected');
    }
}
