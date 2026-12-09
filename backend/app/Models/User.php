<?php

namespace App\Models;

use App\Enums\UserStatus;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;
use Spatie\Permission\Traits\HasRoles;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, HasRoles, Notifiable;

    protected $fillable = [
        'first_name', 'last_name', 'phone', 'email', 'password', 'region_id', 'status',
    ];

    protected $hidden = ['password', 'remember_token'];

    protected function casts(): array
    {
        return [
            'phone_verified_at' => 'datetime',
            'password' => 'hashed',
            'status' => UserStatus::class,
        ];
    }

    public function region(): BelongsTo
    {
        return $this->belongsTo(Region::class);
    }

    /** Uniformise un numéro : supprime espaces et séparateurs, ajoute +237 aux numéros à 9 chiffres commençant par 6. */
    public static function normalizePhone(string $phone): string
    {
        $p = preg_replace('/[\s\-\.\(\)]/', '', $phone);
        if (preg_match('/^6\d{8}$/', $p)) {
            $p = '+237' . $p;
        }
        return $p;
    }
}
