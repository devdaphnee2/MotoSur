<?php

namespace Tests\Feature;

use App\Models\Region;
use App\Models\Syndicat;
use Database\Seeders\RegionSeeder;
use Database\Seeders\RolesAndPermissionsSeeder;
use Database\Seeders\SyndicatSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SyndicatTest extends TestCase
{
    // RefreshDatabase : la base de test (SQLite en mémoire) est vidée avant
    // chaque test. Ta base MySQL de développement n'est jamais touchée.
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class, SyndicatSeeder::class]);
    }

    public function test_one_syndicat_is_created_per_region(): void
    {
        $this->assertSame(10, Syndicat::count());
        $this->assertSame(10, Syndicat::query()->distinct()->count('region_id'));
    }

    public function test_public_can_list_the_syndicats_of_a_region(): void
    {
        $region = Region::where('code', 'LT')->first();

        $this->getJson("/api/regions/{$region->id}/syndicats")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.region_id', $region->id);
    }

    public function test_unknown_region_returns_404(): void
    {
        $this->getJson('/api/regions/9999/syndicats')
            ->assertStatus(404)
            ->assertJsonPath('success', false);
    }

    public function test_public_list_does_not_expose_the_president(): void
    {
        $res = $this->getJson('/api/regions/' . Region::first()->id . '/syndicats');

        $this->assertStringNotContainsString('president', $res->getContent());
    }
}
