<?php

namespace Database\Seeders;

use App\Models\Region;
use App\Models\Syndicat;
use Illuminate\Database\Seeder;

/** Crée un syndicat par région. Les noms sont des exemples fictifs. */
class SyndicatSeeder extends Seeder
{
    public function run(): void
    {
        foreach (Region::orderBy('name')->get() as $region) {
            // updateOrCreate : on peut relancer le seeder sans créer de doublon.
            // Le premier tableau identifie l'enregistrement (la région), le
            // second donne les valeurs à écrire.
            Syndicat::updateOrCreate(
                ['region_id' => $region->id],
                ['name' => 'Syndicat des moto-taxis - ' . $region->name],
            );
        }
    }
}
