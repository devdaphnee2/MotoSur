<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Syndicat extends Model
{
    // Les colonnes qu'on a le droit de remplir en une fois (protection contre
    // l'affectation de masse : rien d'autre ne peut être injecté).
    protected $fillable = ['name', 'region_id', 'president_user_id'];

    /** La région du syndicat (un syndicat appartient à UNE région). */
    public function region(): BelongsTo
    {
        return $this->belongsTo(Region::class);
    }

    /** Le président : un utilisateur, ou null. */
    public function president(): BelongsTo
    {
        // Le 2e paramètre indique le nom de la colonne, car il ne suit pas
        // la convention de Laravel ("user_id").
        return $this->belongsTo(User::class, 'president_user_id');
    }
}
