<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Region extends Model
{
    protected $fillable = ['name', 'code'];

    /** Le syndicat de la région (une région en a un seul). */
    public function syndicat(): HasOne
    {
        return $this->hasOne(Syndicat::class);
    }
}
