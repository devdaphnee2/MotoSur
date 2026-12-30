<?php

namespace App\Http\Requests;

use App\Models\Syndicat;
use App\Models\User;
use Closure;
use Illuminate\Foundation\Http\FormRequest;

/**
 * Valide la désignation d'un président.
 *  - user_id = l'identifiant d'un conducteur : on le désigne ;
 *  - user_id = null : on retire le président.
 */
class AssignPresidentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'user_id' => [
                // bail : on s'arrête à la première règle qui échoue.
                'bail',
                // present : la clé doit être envoyée, même avec la valeur null.
                // Un corps vide ne retire donc jamais un président par erreur.
                'present',
                'nullable',
                'integer',
                'exists:users,id',
                function (string $attribute, mixed $value, Closure $fail) {
                    if ($value === null) {
                        return; // retrait du président : rien à vérifier
                    }

                    $user = User::find($value);
                    if (! $user || ! $user->hasRole('driver')) {
                        $fail('Seul un conducteur peut être désigné président.');
                        return;
                    }

                    // Un président ne dirige qu'UN seul syndicat (hors celui-ci).
                    $alreadyElsewhere = Syndicat::where('president_user_id', $value)
                        ->where('id', '!=', $this->route('syndicat')->id)
                        ->exists();

                    if ($alreadyElsewhere) {
                        $fail('Ce conducteur préside déjà un autre syndicat.');
                        return;
                    }
                    // Le président doit être de la même région que le syndicat.
                    if ((int) $user->region_id !== (int) $this->route('syndicat')->region_id) {
                        $fail('Le président doit être de la région du syndicat.');
                    }
                },
            ],
        ];
    }
}
