<?php

namespace Tests\Feature;

use App\Models\Region;
use App\Models\User;
use App\Services\Otp\OtpSender;
use App\Services\OtpService;
use Database\Seeders\RegionSeeder;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FakeOtpSender implements OtpSender
{
    public ?string $code = null;

    public function send(string $phone, string $code, string $purpose): void
    {
        $this->code = $code;
    }
}

class AuthTest extends TestCase
{
    use RefreshDatabase;

    private FakeOtpSender $sender;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class]);
        $this->sender = new FakeOtpSender();
        $this->app->instance(OtpSender::class, $this->sender);
    }

    private function payload(array $o = []): array
    {
        return array_merge([
            'first_name' => 'Awa', 'last_name' => 'Mbarga', 'phone' => '655000111',
            'password' => 'Password123!', 'password_confirmation' => 'Password123!',
            'region_id' => Region::first()->id, 'role' => 'client',
        ], $o);
    }

    private function registerAndVerify(): string
    {
        $this->postJson('/api/auth/register', $this->payload())->assertCreated();
        $res = $this->postJson('/api/auth/otp/verify', ['phone' => '+237655000111', 'code' => $this->sender->code]);
        $res->assertOk();

        return $res->json('data.token');
    }

    public function test_register_creates_pending_user_and_sends_otp(): void
    {
        $res = $this->postJson('/api/auth/register', $this->payload());

        $res->assertCreated()->assertJsonPath('data.user.status', 'pending');
        $this->assertNotNull($this->sender->code);
        $this->assertDatabaseHas('users', ['phone' => '+237655000111']);
        $this->assertStringNotContainsString('password', $res->getContent());
    }

    public function test_verify_otp_activates_account_and_returns_token(): void
    {
        $this->postJson('/api/auth/register', $this->payload());

        $this->postJson('/api/auth/otp/verify', ['phone' => '655000111', 'code' => $this->sender->code])
            ->assertOk()
            ->assertJsonPath('data.user.status', 'active')
            ->assertJsonStructure(['data' => ['token', 'token_type', 'user']]);
    }

    public function test_wrong_otp_is_refused(): void
    {
        $this->postJson('/api/auth/register', $this->payload());

        $this->postJson('/api/auth/otp/verify', ['phone' => '655000111', 'code' => '000000'])
            ->assertStatus(422)->assertJsonPath('errors.code', 'OTP_INVALID');
    }

    public function test_otp_cannot_be_reused(): void
    {
        $this->postJson('/api/auth/register', $this->payload());
        $code = $this->sender->code;

        $this->postJson('/api/auth/otp/verify', ['phone' => '655000111', 'code' => $code])->assertOk();
        $this->postJson('/api/auth/otp/verify', ['phone' => '655000111', 'code' => $code])->assertStatus(422);
    }

    public function test_expired_otp_is_refused(): void
    {
        $this->postJson('/api/auth/register', $this->payload());
        $code = $this->sender->code;

        $this->travel(6)->minutes();

        $this->postJson('/api/auth/otp/verify', ['phone' => '655000111', 'code' => $code])
            ->assertStatus(422)->assertJsonPath('errors.code', 'OTP_EXPIRED');
    }

    public function test_otp_locks_after_five_wrong_attempts(): void
    {
        $user = User::factory()->unverified()->create();
        $service = app(OtpService::class);
        $code = $service->issue($user, 'register');

        for ($i = 1; $i <= 4; $i++) {
            $this->assertSame('invalid', $service->check($user, 'register', '000000'));
        }
        $this->assertSame('locked', $service->check($user, 'register', '000000'));
        $this->assertSame('locked', $service->check($user, 'register', $code));   // même le bon code
    }

    public function test_unverified_user_cannot_login(): void
    {
        $this->postJson('/api/auth/register', $this->payload());

        $this->postJson('/api/auth/login', ['login' => '655000111', 'password' => 'Password123!'])
            ->assertStatus(403)->assertJsonPath('errors.code', 'PHONE_NOT_VERIFIED');
    }

    public function test_login_returns_token_roles_and_permissions(): void
    {
        $admin = User::factory()->create(['email' => 'admin@motosur.test']);
        $admin->assignRole('admin');

        $res = $this->postJson('/api/auth/login', ['login' => 'admin@motosur.test', 'password' => 'Password123!']);

        $res->assertOk()->assertJsonPath('data.user.roles.0', 'admin');
        $this->assertContains('applications.view', $res->json('data.user.permissions'));
        $this->assertNotContains('tariffs.manage', $res->json('data.user.permissions'));
    }

    public function test_wrong_password_returns_401(): void
    {
        User::factory()->create(['phone' => '+237655000222']);

        $this->postJson('/api/auth/login', ['login' => '655000222', 'password' => 'mauvais'])
            ->assertStatus(401)->assertJsonPath('success', false);
    }

    public function test_me_requires_authentication(): void
    {
        $this->getJson('/api/me')->assertStatus(401)->assertJsonPath('success', false);
    }

    public function test_me_returns_profile_without_password(): void
    {
        $token = $this->registerAndVerify();

        $res = $this->withToken($token)->getJson('/api/me');

        $res->assertOk()->assertJsonPath('data.phone', '+237655000111');
        $this->assertStringNotContainsString('password', $res->getContent());
    }

    public function test_logout_revokes_token(): void
    {
        $token = $this->registerAndVerify();

        $this->withToken($token)->postJson('/api/auth/logout')->assertOk();
        $this->app['auth']->forgetGuards();

        $this->withToken($token)->getJson('/api/me')->assertStatus(401);
    }

    public function test_password_can_be_reset_with_otp(): void
    {
        $user = User::factory()->create(['phone' => '+237655000333']);

        $this->postJson('/api/auth/otp/send', ['phone' => '655000333', 'purpose' => 'reset'])->assertOk();

        $this->postJson('/api/auth/password/reset', [
            'phone' => '655000333', 'code' => $this->sender->code,
            'password' => 'NouveauMotDePasse1!', 'password_confirmation' => 'NouveauMotDePasse1!',
        ])->assertOk();

        $this->postJson('/api/auth/login', ['login' => '655000333', 'password' => 'NouveauMotDePasse1!'])->assertOk();
    }
}
