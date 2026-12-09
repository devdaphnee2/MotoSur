<?php

namespace Database\Seeders;

use App\Enums\UserStatus;
use App\Models\Region;
use App\Models\User;
use Illuminate\Database\Seeder;

/** Comptes de démonstration FICTIFS, uniquement en local et en test. */
class DemoUsersSeeder extends Seeder
{
    public function run(): void
    {
        $region = Region::where('code', 'LT')->first();

        $accounts = [
            ['phone' => '+237600000001', 'email' => null, 'first_name' => 'Client', 'last_name' => 'Test', 'role' => 'client'],
            ['phone' => '+237600000002', 'email' => null, 'first_name' => 'Conducteur', 'last_name' => 'Test', 'role' => 'driver'],
            ['phone' => '+237600000003', 'email' => 'admin@motosur.test', 'first_name' => 'Admin', 'last_name' => 'Test', 'role' => 'admin'],
            ['phone' => '+237600000004', 'email' => 'superadmin@motosur.test', 'first_name' => 'Super', 'last_name' => 'Admin', 'role' => 'super_admin'],
        ];

        foreach ($accounts as $a) {
            $user = User::updateOrCreate(['phone' => $a['phone']], [
                'first_name' => $a['first_name'],
                'last_name' => $a['last_name'],
                'email' => $a['email'],
                'password' => 'Password123!',          // mot de passe de développement, pas un vrai
                'region_id' => $region?->id,
                'status' => UserStatus::Active,
            ]);
            $user->forceFill(['phone_verified_at' => now()])->save();
            $user->syncRoles([$a['role']]);
        }
    }
}
