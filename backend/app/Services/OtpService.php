<?php

namespace App\Services;

use App\Models\OtpCode;
use App\Models\User;
use App\Services\Otp\OtpSender;

class OtpService
{
    public const TTL_MINUTES = 5;
    public const MAX_ATTEMPTS = 5;

    public function __construct(private OtpSender $sender)
    {
    }

    /** Génère un nouveau code (les anciens non utilisés sont invalidés) et l'envoie. */
    public function issue(User $user, string $purpose): string
    {
        OtpCode::where('user_id', $user->id)
            ->where('purpose', $purpose)
            ->whereNull('consumed_at')
            ->delete();

        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        OtpCode::create([
            'user_id' => $user->id,
            'purpose' => $purpose,
            'code_hash' => $this->hash($code),
            'expires_at' => now()->addMinutes(self::TTL_MINUTES),
        ]);

        $this->sender->send($user->phone, $code, $purpose);

        return $code;
    }

    /** Retourne : ok | invalid | expired | locked */
    public function check(User $user, string $purpose, string $code): string
    {
        $otp = OtpCode::where('user_id', $user->id)
            ->where('purpose', $purpose)
            ->whereNull('consumed_at')
            ->latest('id')
            ->first();

        if (! $otp || $otp->expires_at->isPast()) {
            return 'expired';
        }

        if ($otp->attempts >= self::MAX_ATTEMPTS) {
            return 'locked';
        }

        $otp->increment('attempts');

        if (! hash_equals($otp->code_hash, $this->hash($code))) {
            return $otp->attempts >= self::MAX_ATTEMPTS ? 'locked' : 'invalid';
        }

        $otp->update(['consumed_at' => now()]);

        return 'ok';
    }

    private function hash(string $code): string
    {
        return hash_hmac('sha256', $code, config('app.key'));
    }
}
