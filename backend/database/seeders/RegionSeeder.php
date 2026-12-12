<?php

namespace Database\Seeders;

use App\Models\Region;
use Illuminate\Database\Seeder;

class RegionSeeder extends Seeder
{
    public function run(): void
    {
        $regions = [
            'Adamaoua' => 'AD', 'Centre' => 'CE', 'Est' => 'ES', 'Extrême-Nord' => 'EN',
            'Littoral' => 'LT', 'Nord' => 'NO', 'Nord-Ouest' => 'NW', 'Ouest' => 'OU',
            'Sud' => 'SU', 'Sud-Ouest' => 'SW',
        ];

        foreach ($regions as $name => $code) {
            Region::updateOrCreate(['code' => $code], ['name' => $name]);
        }
    }
}
