<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/** Valide la création et la modification d'un syndicat. */
class SyndicatRequest extends FormRequest
{
    /** L'accès est déjà contrôlé par la permission "syndicats.manage" sur la route. */
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        // À la modification, la route contient le syndicat ; à la création, null.
        $syndicat = $this->route('syndicat');

        return [
            'name' => ['required', 'string', 'max:150'],
            'region_id' => [
                'required', 'integer', 'exists:regions,id',
                // Une région n'a qu'UN syndicat. À la modification, on ignore le
                // syndicat lui-même, sinon il serait en conflit avec sa propre région.
                Rule::unique('syndicats', 'region_id')->ignore($syndicat?->id),
                function (string $attribute, mixed $value, \Closure $fail) use ($syndicat) {
                    if ($syndicat?->president_user_id && (int) $value !== (int) $syndicat->region_id) {
                        $fail('Retirez le président avant de changer la région.');
                    }
                },
            ],
        ];
    }

    public function messages(): array
    {
        return [
            'name.required' => 'Le nom du syndicat est obligatoire.',
            'region_id.required' => 'La région est obligatoire.',
            'region_id.exists' => 'Cette région n\'existe pas.',
            'region_id.unique' => 'Cette région a déjà un syndicat.',
        ];
    }
}
