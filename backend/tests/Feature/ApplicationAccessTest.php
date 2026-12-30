<?php

namespace Tests\Feature;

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

class ApplicationAccessTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class, SyndicatSeeder::class]);
        Storage::fake('local');
    }

    private function userWithRole(string $role): User
    {
        $user = User::factory()->create(['region_id' => Syndicat::first()->region_id]);
        $user->assignRole($role);

        return $user;
    }

    public function test_a_client_cannot_see_applications(): void
    {
        Sanctum::actingAs($this->userWithRole('client'));

        $this->getJson('/api/admin/applications')->assertForbidden();
        $this->getJson('/api/admin/applications/history')->assertForbidden();
    }

    public function test_a_president_cannot_see_applications(): void
    {
        $president = $this->userWithRole('driver');
        Syndicat::first()->update(['president_user_id' => $president->id]);
        Sanctum::actingAs($president);

        $this->getJson('/api/admin/applications')->assertForbidden();
        $this->getJson('/api/admin/applications/history')->assertForbidden();
    }

    public function test_an_expired_document_link_is_refused(): void
    {
        // Un conducteur envoie un document.
        Sanctum::actingAs($this->userWithRole('driver'));
        $this->putJson('/api/driver/application', [
            'syndicat_id' => Syndicat::first()->id,
            'vehicle_brand' => 'Yamaha',
            'vehicle_model' => 'YBR 125',
            'vehicle_color' => 'Rouge',
            'vehicle_plate' => 'LT-999-ZZ',
        ])->assertOk();
        $documentId = $this->postJson('/api/driver/application/documents', [
            'type' => 'cni',
            'document' => UploadedFile::fake()->create('cni.pdf', 100, 'application/pdf'),
        ])->assertCreated()->json('data.id');
        $applicationId = $this->getJson('/api/driver/application')->json('data.id');

        // L'administrateur obtient un lien, valable 10 minutes.
        Sanctum::actingAs($this->userWithRole('admin'));
        $url = $this->getJson("/api/admin/applications/$applicationId/documents/$documentId/url")
            ->assertOk()->json('data.url');

        $this->get($url)->assertOk();

        $this->travel(11)->minutes();
        $this->get($url)->assertForbidden();
    }
}
