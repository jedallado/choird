<?php

use App\Enums\Models\PostModelEnum;
use App\Models\User;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create(PostModelEnum::tableName(), function (Blueprint $table) {
            $table->id();
            $table->text(PostModelEnum::body());
            $table->foreignId(PostModelEnum::createdByUserId())
                ->constrained((new User)->getTable())
                ->cascadeOnUpdate()
                ->restrictOnDelete();
            $table->timestamps();

            $table->index(PostModelEnum::createdAt());
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists(PostModelEnum::tableName());
    }
};
