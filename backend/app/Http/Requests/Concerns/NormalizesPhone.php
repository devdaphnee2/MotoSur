<?php

namespace App\Http\Requests\Concerns;

use App\Models\User;

trait NormalizesPhone
{
    protected function prepareForValidation(): void
    {
        if ($this->has('phone')) {
            $this->merge(['phone' => User::normalizePhone((string) $this->input('phone'))]);
        }
    }
}
