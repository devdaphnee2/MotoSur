<?php

namespace App\Policies;

use App\Models\User;

/** Règles d'accès aux syndicats. Laravel l'associe automatiquement au modèle Syndicat. */
class SyndicatPolicy
{
    /** Consulter les syndicats dans l'administration. */
    public function view(User $user): bool
    {
        return $user->can('syndicats.view');
    }

    /** Créer, modifier, supprimer, désigner un président. */
    public function manage(User $user): bool
    {
        return $user->can('syndicats.manage');
    }
}
