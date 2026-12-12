<?php

namespace App\Http\Controllers\Api;

use App\Enums\UserStatus;
use App\Http\Controllers\Controller;
use App\Http\Requests\LoginRequest;
use App\Http\Requests\RegisterRequest;
use App\Http\Requests\ResetPasswordRequest;
use App\Http\Requests\SendOtpRequest;
use App\Http\Requests\UpdateProfileRequest;
use App\Http\Requests\VerifyOtpRequest;
use App\Http\Resources\UserResource;
use App\Http\Responses\ApiResponse;
use App\Models\User;
use App\Services\OtpService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use OpenApi\Attributes as OA;

class AuthController extends Controller
{
    public function __construct(private OtpService $otp)
    {
    }

    #[OA\Post(path: '/api/auth/register', summary: 'Créer un compte client ou conducteur', tags: ['Authentification'])]
    #[OA\Response(response: 201, description: 'Compte créé, OTP envoyé')]
    #[OA\Response(response: 422, description: 'Données invalides')]
    public function register(RegisterRequest $request): JsonResponse
    {
        $data = $request->validated();

        $user = DB::transaction(function () use ($data) {
            $user = User::create([
                'first_name' => $data['first_name'],
                'last_name' => $data['last_name'],
                'phone' => $data['phone'],
                'email' => $data['email'] ?? null,
                'password' => $data['password'],
                'region_id' => $data['region_id'],
                'status' => UserStatus::Pending,
            ]);
            $user->assignRole($data['role']);

            return $user;
        });

        $code = $this->otp->issue($user, 'register');

        return ApiResponse::success(
            $this->withDebug(['user' => UserResource::make($user->load('region'))->resolve()], $code),
            'Compte créé. Un code de vérification a été envoyé.',
            201
        );
    }

    #[OA\Post(path: '/api/auth/otp/send', summary: 'Envoyer ou renvoyer un OTP (simulé)', tags: ['Authentification'])]
    #[OA\Response(response: 200, description: 'Réponse neutre')]
    public function sendOtp(SendOtpRequest $request): JsonResponse
    {
        $purpose = $request->validated('purpose') ?? 'register';
        $user = User::where('phone', $request->validated('phone'))->first();
        $code = null;

        if ($user && ($purpose === 'reset' || $user->status === UserStatus::Pending)) {
            $code = $this->otp->issue($user, $purpose);
        }

        // Réponse identique que le numéro existe ou non (pas d'énumération des comptes).
        return ApiResponse::success(
            $this->withDebug(['sent' => true], $code),
            'Si le numéro existe, un code a été envoyé.'
        );
    }

    #[OA\Post(path: '/api/auth/otp/verify', summary: 'Vérifier le téléphone avec le code reçu', tags: ['Authentification'])]
    #[OA\Response(response: 200, description: 'Téléphone vérifié, jeton renvoyé')]
    #[OA\Response(response: 422, description: 'Code invalide ou expiré')]
    public function verifyOtp(VerifyOtpRequest $request): JsonResponse
    {
        $user = User::where('phone', $request->validated('phone'))->first();

        if (! $user) {
            return $this->otpError('invalid');
        }

        $result = $this->otp->check($user, 'register', $request->validated('code'));
        if ($result !== 'ok') {
            return $this->otpError($result);
        }

        $user->forceFill(['phone_verified_at' => now(), 'status' => UserStatus::Active])->save();

        return $this->tokenResponse($user, 'Téléphone vérifié.');
    }

    #[OA\Post(path: '/api/auth/login', summary: 'Connexion par téléphone ou e-mail', tags: ['Authentification'])]
    #[OA\Response(response: 200, description: 'Connexion réussie')]
    #[OA\Response(response: 401, description: 'Identifiants incorrects')]
    #[OA\Response(response: 403, description: 'Compte non vérifié ou suspendu')]
    public function login(LoginRequest $request): JsonResponse
    {
        $login = trim($request->validated('login'));
        $isEmail = filter_var($login, FILTER_VALIDATE_EMAIL) !== false;

        $user = User::where(
            $isEmail ? 'email' : 'phone',
            $isEmail ? strtolower($login) : User::normalizePhone($login)
        )->first();

        if (! $user || ! Hash::check($request->validated('password'), $user->password)) {
            return ApiResponse::error('Identifiants incorrects.', 401, ['code' => 'INVALID_CREDENTIALS']);
        }

        if ($user->status === UserStatus::Pending) {
            return ApiResponse::error('Téléphone non vérifié.', 403, ['code' => 'PHONE_NOT_VERIFIED']);
        }

        if ($user->status === UserStatus::Suspended) {
            return ApiResponse::error('Compte suspendu.', 403, ['code' => 'ACCOUNT_SUSPENDED']);
        }

        return $this->tokenResponse($user, 'Connexion réussie.');
    }

    #[OA\Post(path: '/api/auth/logout', summary: 'Déconnexion (révoque le jeton)', tags: ['Authentification'], security: [['sanctum' => []]])]
    #[OA\Response(response: 200, description: 'Déconnecté')]
    public function logout(Request $request): JsonResponse
    {
        $token = $request->user()->currentAccessToken();
        if ($token && method_exists($token, 'delete')) {
            $token->delete();
        }

        return ApiResponse::success(null, 'Déconnexion réussie.');
    }

    #[OA\Post(path: '/api/auth/password/reset', summary: 'Réinitialiser le mot de passe avec un OTP', tags: ['Authentification'])]
    #[OA\Response(response: 200, description: 'Mot de passe modifié')]
    public function resetPassword(ResetPasswordRequest $request): JsonResponse
    {
        $user = User::where('phone', $request->validated('phone'))->first();

        if (! $user) {
            return $this->otpError('invalid');
        }

        $result = $this->otp->check($user, 'reset', $request->validated('code'));
        if ($result !== 'ok') {
            return $this->otpError($result);
        }

        $user->forceFill([
            'password' => $request->validated('password'),
            'phone_verified_at' => $user->phone_verified_at ?? now(),
            'status' => $user->status === UserStatus::Pending ? UserStatus::Active : $user->status,
        ])->save();
        $user->tokens()->delete();   // toutes les sessions sont fermées

        return ApiResponse::success(null, 'Mot de passe réinitialisé.');
    }

    #[OA\Get(path: '/api/me', summary: 'Profil, rôles et permissions', tags: ['Profil'], security: [['sanctum' => []]])]
    #[OA\Response(response: 200, description: 'Profil de l’utilisateur connecté')]
    public function me(Request $request): JsonResponse
    {
        return ApiResponse::success(UserResource::make($request->user()->load('region'))->resolve());
    }

    #[OA\Put(path: '/api/me', summary: 'Modifier son profil', tags: ['Profil'], security: [['sanctum' => []]])]
    #[OA\Response(response: 200, description: 'Profil modifié')]
    public function updateMe(UpdateProfileRequest $request): JsonResponse
    {
        $user = $request->user();
        $user->update($request->validated());

        return ApiResponse::success(UserResource::make($user->load('region'))->resolve(), 'Profil mis à jour.');
    }

    private function tokenResponse(User $user, string $message): JsonResponse
    {
        $token = $user->createToken(request('device_name', 'mobile'))->plainTextToken;

        return ApiResponse::success([
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => UserResource::make($user->load('region'))->resolve(),
        ], $message);
    }

    private function otpError(string $result): JsonResponse
    {
        return match ($result) {
            'expired' => ApiResponse::error('Code expiré. Demandez un nouveau code.', 422, ['code' => 'OTP_EXPIRED']),
            'locked' => ApiResponse::error('Trop de tentatives. Demandez un nouveau code.', 429, ['code' => 'OTP_LOCKED']),
            default => ApiResponse::error('Code incorrect.', 422, ['code' => 'OTP_INVALID']),
        };
    }

    /** En environnement local uniquement, le code est renvoyé pour faciliter les tests (simulation). */
    private function withDebug(array $data, ?string $code): array
    {
        if ($code && app()->environment('local')) {
            $data['otp_debug'] = $code;
        }

        return $data;
    }
}
