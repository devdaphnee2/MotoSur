<?php

namespace Tests\Feature;

use App\Models\Driver;
use App\Models\Payment;
use App\Models\Region;
use App\Models\User;
use Database\Seeders\RegionSeeder;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PaymentTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RegionSeeder::class, RolesAndPermissionsSeeder::class]);
    }

    private function createClient(): User
    {
        $client = User::factory()->create(['region_id' => Region::first()->id]);
        $client->assignRole('client');
        return $client;
    }

    private function createApprovedDriver(): User
    {
        $driver = User::factory()->create(['region_id' => Region::first()->id]);
        $driver->assignRole('driver');
        Driver::create([
            'user_id' => $driver->id,
            'status' => 'approved',
            'available' => true,
        ]);
        return $driver;
    }

    public function test_client_can_initiate_and_cancel_cash_payment(): void
    {
        $client = $this->createClient();
        $driver = $this->createApprovedDriver();
        Sanctum::actingAs($client);

        $response = $this->postJson('/api/payments', [
            'ride_id' => 42,
            'driver_id' => $driver->id,
            'amount' => 2500,
            'method' => 'cash',
        ])->assertCreated()
            ->assertJsonPath('data.status', 'pending');

        $paymentId = $response->json('data.id');
        $this->postJson("/api/payments/{$paymentId}/cancel")
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');

        $this->assertDatabaseHas('payments', [
            'id' => $paymentId,
            'status' => 'cancelled',
        ]);
    }

    public function test_driver_can_confirm_cash_payment_and_receipt_is_generated(): void
    {
        $client = $this->createClient();
        $driver = $this->createApprovedDriver();
        Sanctum::actingAs($client);

        $response = $this->postJson('/api/payments', [
            'driver_id' => $driver->id,
            'amount' => 3000,
            'method' => 'cash',
        ]);
        $paymentId = $response->json('data.id');

        Sanctum::actingAs($driver);
        $this->postJson("/api/payments/{$paymentId}/confirm")
            ->assertOk()
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonStructure(['data' => ['receipt_number', 'paid_at']]);

        $this->assertNotNull(Payment::findOrFail($paymentId)->receipt_number);
    }

    public function test_mobile_money_requires_phone_and_provider(): void
    {
        $client = $this->createClient();
        $driver = $this->createApprovedDriver();
        Sanctum::actingAs($client);

        $this->postJson('/api/payments', [
            'driver_id' => $driver->id,
            'amount' => 3000,
            'method' => 'mobile_money',
        ])->assertUnprocessable();

        $this->postJson('/api/payments', [
            'driver_id' => $driver->id,
            'amount' => 3000,
            'method' => 'mobile_money',
            'phone' => '+237600000000',
            'provider' => 'MTN',
        ])->assertCreated()
            ->assertJsonPath('data.status', 'pending');
    }

    public function test_admin_can_refund_completed_payment(): void
    {
        $client = $this->createClient();
        $driver = $this->createApprovedDriver();
        $payment = Payment::create([
            'client_id' => $client->id,
            'driver_id' => $driver->id,
            'amount' => 2000,
            'currency' => 'XAF',
            'method' => 'cash',
            'status' => Payment::STATUS_COMPLETED,
            'paid_at' => now(),
            'receipt_number' => 'MS-TEST-1',
        ]);

        $admin = User::factory()->create();
        $admin->assignRole('admin');
        Sanctum::actingAs($admin);

        $this->postJson("/api/admin/payments/{$payment->id}/refund")
            ->assertOk()
            ->assertJsonPath('data.status', 'refunded');

        $this->getJson('/api/admin/payments')
            ->assertOk()
            ->assertJsonCount(1, 'data.data');
    }

    public function test_unrelated_user_cannot_view_payment(): void
    {
        $client = $this->createClient();
        $driver = $this->createApprovedDriver();
        $payment = Payment::create([
            'client_id' => $client->id,
            'driver_id' => $driver->id,
            'amount' => 2000,
            'method' => 'cash',
            'status' => Payment::STATUS_PENDING,
        ]);

        $other = $this->createClient();
        Sanctum::actingAs($other);

        $this->getJson("/api/payments/{$payment->id}")
            ->assertForbidden();
    }
}
