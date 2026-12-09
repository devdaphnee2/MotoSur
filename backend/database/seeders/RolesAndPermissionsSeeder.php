<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Spatie\Permission\Models\Permission;
use Spatie\Permission\Models\Role;
use Spatie\Permission\PermissionRegistrar;

class RolesAndPermissionsSeeder extends Seeder
{
    public function run(): void
    {
        app()[PermissionRegistrar::class]->forgetCachedPermissions();

        $permissions = [
            'applications.view', 'applications.view_documents', 'applications.decide',
            'syndicats.view', 'syndicats.manage',
            'admins.manage', 'roles.manage', 'audit.view', 'settings.manage',
            'tariffs.view', 'tariffs.manage',
            'supervision.view', 'supervision.view_active_rides', 'supervision.view_all_regions',
            'alerts.view', 'alerts.handle',
            'complaints.view', 'complaints.handle',
            'rides.view', 'clients.view', 'drivers.view',
            'ratings.view', 'payments.view',
            'stats.view', 'stats.view_global',
            'observations.create',
        ];

        foreach ($permissions as $name) {
            Permission::findOrCreate($name, 'web');
        }

        // Clients et conducteurs : aucune permission d'administration.
        Role::findOrCreate('client', 'web');
        Role::findOrCreate('driver', 'web');

        // Administrateur : permissions opérationnelles uniquement (pas de tarifs, paramètres, comptes admin, audit).
        Role::findOrCreate('admin', 'web')->syncPermissions([
            'applications.view', 'applications.view_documents', 'applications.decide',
            'syndicats.view',
            'supervision.view', 'supervision.view_active_rides',
            'alerts.view', 'alerts.handle',
            'complaints.view', 'complaints.handle',
            'rides.view', 'clients.view', 'drivers.view',
            'ratings.view', 'stats.view', 'observations.create',
            // 'payments.view' : droit de l'administrateur sur les paiements À valider par l'équipe.
        ]);

        // Super administrateur : toutes les permissions. À relancer quand une tâche ajoute des permissions.
        Role::findOrCreate('super_admin', 'web')->syncPermissions(Permission::all());
    }
}
