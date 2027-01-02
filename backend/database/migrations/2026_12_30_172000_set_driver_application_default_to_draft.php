<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Old code marked saved-but-unsubmitted applications as submitted without a timestamp.
        DB::table('driver_applications')
            ->where('status', 'submitted')
            ->whereNull('submitted_at')
            ->update(['status' => 'draft']);

        Schema::table('driver_applications', function (Blueprint $table) {
            $table->string('status')->default('draft')->change();
        });
    }

    public function down(): void
    {
        DB::table('driver_applications')
            ->where('status', 'draft')
            ->whereNull('submitted_at')
            ->update(['status' => 'submitted']);

        Schema::table('driver_applications', function (Blueprint $table) {
            $table->string('status')->default('submitted')->change();
        });
    }
};
