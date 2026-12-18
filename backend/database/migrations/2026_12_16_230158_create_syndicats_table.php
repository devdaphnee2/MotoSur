<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /** Crée la table "syndicats" : un syndicat par région, avec un président facultatif. */
    public function up(): void
    {
        Schema::create('syndicats', function (Blueprint $table) {
            $table->id();
            $table->string('name');

            // Un syndicat par région : "unique" empêche d'en créer un deuxième
            // pour la même région.
            $table->foreignId('region_id')->unique()->constrained('regions');

            // Le président est un utilisateur (un conducteur). "nullable" : un
            // syndicat peut ne pas avoir de président. "unique" : un utilisateur
            // ne peut présider qu'UN seul syndicat. "nullOnDelete" : si
            // l'utilisateur est supprimé, le syndicat reste, sans président.
            $table->foreignId('president_user_id')
                ->nullable()
                ->unique()
                ->constrained('users')
                ->nullOnDelete();

            $table->timestamps();
        });
    }

    /** Annule la migration (php artisan migrate:rollback). */
    public function down(): void
    {
        Schema::dropIfExists('syndicats');
    }
};
