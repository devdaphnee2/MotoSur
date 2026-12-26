<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SyndicatAdminResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'region' => $this->region
                ? ['id' => $this->region->id, 'name' => $this->region->name]
                : null,
            // Le président, ou null s'il n'y en a pas.
            'president' => $this->president
                ? [
                    'id' => $this->president->id,
                    'first_name' => $this->president->first_name,
                    'last_name' => $this->president->last_name,
                    'phone' => $this->president->phone,
                ]
                : null,
        ];
    }
}
