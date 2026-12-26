<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class DriverApplication extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'syndicat_id',
        'vehicle_brand',
        'vehicle_model',
        'vehicle_color',
        'vehicle_plate',
        'status',
        'rejection_reason',
        'decided_by',
        'submitted_at',
        'decided_at',
    ];

    protected function casts(): array
    {
        return [
            'submitted_at' => 'datetime',
            'decided_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function syndicat(): BelongsTo
    {
        return $this->belongsTo(Syndicat::class);
    }

    public function decidedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'decided_by');
    }

    public function documents(): HasMany
    {
        return $this->hasMany(DriverDocument::class, 'application_id');
    }
}
