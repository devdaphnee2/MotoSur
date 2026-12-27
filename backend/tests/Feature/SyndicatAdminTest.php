<?php

namespace Tests\Feature;

use App\Models\Region;
use App\Models\Syndicat;
use App\Models\User;
use Database\Seeders\RegionSeeder;
use Database\Seeders\RolesAndPermissionsSeeder;
use Database\Seeders\SyndicatSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SyndicatAdminTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class, SyndicatSeeder::class]);
    }

    /** Crée un utilisateur avec ce rôle et le connecte pour les requêtes suivantes. */
    private function actingAsRole(string $role): User
    {
        $user = User::factory()->create();
        $user->assignRole($role);
        Sanctum::actingAs($user);

        return $user;
    }

    /** Crée un conducteur (sans le connecter). */
    private function driver(?int $regionId = null): User
    {
        $user = User::factory()->create([
            'region_id' => $regionId ?? Syndicat::first()->region_id,
        ]);
        $user->assignRole('driver');

        return $user;
    }

    public function test_anonymous_cannot_list_syndicats(): void
    {
        $this->getJson('/api/admin/syndicats')->assertStatus(401);
    }

    public function test_client_cannot_list_syndicats(): void
    {
        $this->actingAsRole('client');

        $this->getJson('/api/admin/syndicats')->assertStatus(403);
    }

    public function test_admin_can_list_syndicats_with_their_president(): void
    {
        $this->actingAsRole('admin');

        $this->getJson('/api/admin/syndicats')
            ->assertOk()
            ->assertJsonCount(10, 'data')
            ->assertJsonPath('data.0.president', null);
    }

    public function test_admin_cannot_create_update_delete_or_assign_a_president(): void
    {
        $this->actingAsRole('admin');
        $syndicat = Syndicat::first();
        $driver = $this->driver();

        $this->postJson('/api/admin/syndicats', ['name' => 'Test', 'region_id' => Region::first()->id])->assertStatus(403);
        $this->putJson("/api/admin/syndicats/{$syndicat->id}", ['name' => 'Autre', 'region_id' => $syndicat->region_id])->assertStatus(403);
        $this->deleteJson("/api/admin/syndicats/{$syndicat->id}")->assertStatus(403);
        $this->putJson("/api/admin/syndicats/{$syndicat->id}/president", ['user_id' => $driver->id])->assertStatus(403);

        $this->assertSame(10, Syndicat::count());
        $this->assertNull($syndicat->fresh()->president_user_id);
    }

    public function test_super_admin_can_delete_then_create_a_syndicat(): void
    {
        $this->actingAsRole('super_admin');
        $region = Region::where('code', 'LT')->first();

        $this->deleteJson('/api/admin/syndicats/' . $region->syndicat->id)->assertOk();
        $this->assertDatabaseMissing('syndicats', ['region_id' => $region->id]);

        $this->postJson('/api/admin/syndicats', ['name' => 'Nouveau syndicat Littoral', 'region_id' => $region->id])
            ->assertCreated()
            ->assertJsonPath('data.region.name', 'Littoral');
    }

    public function test_a_region_cannot_have_two_syndicats(): void
    {
        $this->actingAsRole('super_admin');

        $this->postJson('/api/admin/syndicats', ['name' => 'Doublon', 'region_id' => Region::first()->id])
            ->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonStructure(['errors' => ['region_id']]);
    }

    public function test_super_admin_can_rename_a_syndicat(): void
    {
        $this->actingAsRole('super_admin');
        $syndicat = Syndicat::first();

        $this->putJson("/api/admin/syndicats/{$syndicat->id}", ['name' => 'Nom modifié', 'region_id' => $syndicat->region_id])
            ->assertOk()
            ->assertJsonPath('data.name', 'Nom modifié');
    }

    public function test_super_admin_can_assign_a_driver_as_president(): void
    {
        $this->actingAsRole('super_admin');
        $syndicat = Syndicat::first();
        $driver = $this->driver();

        $this->putJson("/api/admin/syndicats/{$syndicat->id}/president", ['user_id' => $driver->id])
            ->assertOk()
            ->assertJsonPath('data.president.id', $driver->id);

        $this->assertSame($driver->id, $syndicat->fresh()->president_user_id);
    }

    public function test_a_non_driver_cannot_be_president(): void
    {
        $this->actingAsRole('super_admin');
        $syndicat = Syndicat::first();
        $client = User::factory()->create();
        $client->assignRole('client');

        $this->putJson("/api/admin/syndicats/{$syndicat->id}/president", ['user_id' => $client->id])
            ->assertStatus(422)
            ->assertJsonStructure(['errors' => ['user_id']]);

        $this->assertNull($syndicat->fresh()->president_user_id);
    }

    public function test_a_driver_cannot_preside_two_syndicats(): void
    {
        $this->actingAsRole('super_admin');
        [$first, $second] = Syndicat::orderBy('id')->take(2)->get();
        $driver = $this->driver();

        $this->putJson("/api/admin/syndicats/{$first->id}/president", ['user_id' => $driver->id])->assertOk();

        $this->putJson("/api/admin/syndicats/{$second->id}/president", ['user_id' => $driver->id])
            ->assertStatus(422)
            ->assertJsonStructure(['errors' => ['user_id']]);

        $this->assertNull($second->fresh()->president_user_id);
        $this->assertSame($driver->id, $first->fresh()->president_user_id);
    }

    public function test_president_can_be_removed(): void
    {
        $this->actingAsRole('super_admin');
        $syndicat = Syndicat::first();
        $syndicat->update(['president_user_id' => $this->driver()->id]);

        $this->putJson("/api/admin/syndicats/{$syndicat->id}/president", ['user_id' => null])
            ->assertOk()
            ->assertJsonPath('data.president', null);
    }

    public function test_an_empty_body_does_not_remove_the_president(): void
    {
        $this->actingAsRole('super_admin');
        $syndicat = Syndicat::first();
        $driver = $this->driver();
        $syndicat->update(['president_user_id' => $driver->id]);

        $this->putJson("/api/admin/syndicats/{$syndicat->id}/president", [])->assertStatus(422);

        $this->assertSame($driver->id, $syndicat->fresh()->president_user_id);
    }

    public function test_unknown_user_is_refused(): void
    {
        $this->actingAsRole('super_admin');
        $syndicat = Syndicat::first();

        $this->putJson("/api/admin/syndicats/{$syndicat->id}/president", ['user_id' => 99999])
            ->assertStatus(422);
    }

        public function test_a_president_is_flagged_in_their_own_profile(): void
    {
        $this->actingAsRole('super_admin');
        $syndicat = Syndicat::first();
        $driver = $this->driver();

        $this->putJson("/api/admin/syndicats/{$syndicat->id}/president", ['user_id' => $driver->id])->assertOk();

        // Le conducteur consulte maintenant son propre profil.
        Sanctum::actingAs($driver);
        $this->getJson('/api/me')
            ->assertOk()
            ->assertJsonPath('data.is_president', true)
            ->assertJsonPath('data.syndicat_id', $syndicat->id);
    }

    public function test_a_simple_driver_is_not_a_president(): void
    {
        Sanctum::actingAs($this->driver());

        $this->getJson('/api/me')
            ->assertOk()
            ->assertJsonPath('data.is_president', false)
            ->assertJsonPath('data.syndicat_id', null);
    }

    public function test_a_driver_from_another_region_cannot_be_president(): void
    {
        $this->actingAsRole('super_admin');
        [$first, $second] = Syndicat::orderBy('id')->take(2)->get();
        $driver = $this->driver($second->region_id);

        $this->putJson("/api/admin/syndicats/{$first->id}/president", ['user_id' => $driver->id])
         ->assertStatus(422)
            ->assertJsonStructure(['errors' => ['user_id']]);

        $this->assertNull($first->fresh()->president_user_id);
    }

    public function test_region_cannot_change_while_there_is_a_president(): void
    {
        $this->actingAsRole('super_admin');
        [$first, $second] = Syndicat::orderBy('id')->take(2)->get();
        $first->update(['president_user_id' => $this->driver($first->region_id)->id]);
        $target = $second->region_id;
        $second->delete(); // libère la région visée

        $this->putJson("/api/admin/syndicats/{$first->id}", ['name' => $first->name, 'region_id' => $target])
            ->assertStatus(422)
            ->assertJsonStructure(['errors' => ['region_id']]);
    }

    public function test_syndicat_actions_are_recorded_in_the_audit_log(): void
    {
        $admin = $this->actingAsRole('super_admin');
        $syndicat = Syndicat::first();
        $driver = $this->driver($syndicat->region_id);

        $url = "/api/admin/syndicats/{$syndicat->id}";

        $this->putJson($url, ['name' => 'Nom audité', 'region_id' => $syndicat->region_id])->assertOk();
        $this->putJson("$url/president", ['user_id' => $driver->id])->assertOk();
        $this->putJson("$url/president", ['user_id' => null])->assertOk();
        $this->deleteJson($url)->assertOk();
        $this->postJson('/api/admin/syndicats', ['name' => 'Recréé', 'region_id' => $syndicat->region_id])->assertCreated();

        foreach (['updated', 'president_assigned', 'president_removed', 'deleted', 'created'] as $action) {
            $this->assertDatabaseHas('audit_logs', [
                'user_id' => $admin->id,
                'action' => "syndicat.$action",
            ]);
        }
    }
}
