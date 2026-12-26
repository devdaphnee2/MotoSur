<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureDriverApproved
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        // Ce contrôle est obligatoire côté Laravel : masquer une route côté mobile ne suffit pas.
        abort_unless(
            $user && $user->hasRole('driver') && $user->driver?->status === 'approved',
            403,
            'Conducteur non approuvé.'
        );

        return $next($request);
    }
}
