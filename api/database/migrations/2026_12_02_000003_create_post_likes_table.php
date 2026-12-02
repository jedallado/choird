<?php

use App\Enums\Models\PostLikeModelEnum;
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
        Schema::create(PostLikeModelEnum::tableName(), function (Blueprint $table) {
            $table->id();
            $table->foreignId(PostLikeModelEnum::postId())
                ->constrained(PostModelEnum::tableName())
                ->cascadeOnUpdate()
                ->cascadeOnDelete();
            $table->foreignId(PostLikeModelEnum::userId())
                ->constrained((new User)->getTable())
                ->cascadeOnUpdate()
                ->cascadeOnDelete();
            $table->timestamps();

            $table->unique([
                PostLikeModelEnum::postId(),
                PostLikeModelEnum::userId(),
            ]);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists(PostLikeModelEnum::tableName());
    }
};
