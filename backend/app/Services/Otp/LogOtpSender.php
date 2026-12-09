<?php

namespace App\Services\Otp;

use Illuminate\Support\Facades\Log;

/**
 * SIMULATION : aucun SMS n'est envoyé, le code est écrit dans storage/logs/laravel.log.
 * Un vrai fournisseur sera branché en remplaçant cette classe (décision À valider).
 */
class LogOtpSender implements OtpSender
{
    public function send(string $phone, string $code, string $purpose): void
    {
        Log::info("[OTP SIMULÉ] {$purpose} pour {$phone} : {$code}");
    }
}
