<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            RegionSeeder::class,
            RolesAndPermissionsSeeder::class,
            SyndicatSeeder::class, // après RegionSeeder : il a besoin des régions
        ]);

        if (app()->environment('local', 'testing')) {
            $this->call(DemoUsersSeeder::class);
        }
    }
}
