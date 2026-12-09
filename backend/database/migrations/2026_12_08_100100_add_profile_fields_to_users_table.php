<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('first_name', 100)->after('id');
            $table->string('last_name', 100)->after('first_name');
            $table->string('phone', 20)->unique()->after('last_name');
            $table->foreignId('region_id')->nullable()->after('email')
                ->constrained('regions')->nullOnDelete();
            $table->timestamp('phone_verified_at')->nullable();
            $table->string('status', 20)->default('pending')->index();
        });

        Schema::table('users', function (Blueprint $table) {
            $table->string('email')->nullable()->change();
            $table->dropColumn('name');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('name')->default('');
            $table->dropForeign(['region_id']);
            $table->dropColumn(['first_name', 'last_name', 'phone', 'region_id', 'phone_verified_at', 'status']);
        });
    }
};
