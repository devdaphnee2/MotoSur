<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'first_name' => $this->first_name,
            'last_name' => $this->last_name,
            'phone' => $this->phone,
            'email' => $this->email,
            'region' => $this->region ? ['id' => $this->region->id, 'name' => $this->region->name] : null,
            'status' => $this->status->value,
            'phone_verified' => (bool) $this->phone_verified_at,
            'roles' => $this->getRoleNames()->values(),
            'permissions' => $this->getAllPermissions()->pluck('name')->values(),
            // À remplacer en T07 : le président se déduit du syndicat dont l'utilisateur est président.
            'is_president' => false,
            'syndicat_id' => null,
        ];
    }
}
