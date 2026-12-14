<?php

namespace App\Providers;

use App\Services\Otp\LogOtpSender;
use App\Services\Otp\OtpSender;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // SIMULATION : remplacer LogOtpSender par un vrai fournisseur plus tard.
        $this->app->bind(OtpSender::class, LogOtpSender::class);
    }

    public function boot(): void
    {
        Schema::defaultStringLength(191);

        RateLimiter::for('login', fn (Request $r) =>
            Limit::perMinute(5)->by(strtolower((string) $r->input('login')) . '|' . $r->ip()));

        RateLimiter::for('otp', fn (Request $r) =>
            Limit::perMinute(5)->by((string) $r->input('phone') . '|' . $r->ip()));

        RateLimiter::for('register', fn (Request $r) =>
            Limit::perMinute(10)->by($r->ip()));
    }
}
