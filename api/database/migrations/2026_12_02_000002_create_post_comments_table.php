<?php

use App\Enums\Models\PostCommentModelEnum;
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
        Schema::create(PostCommentModelEnum::tableName(), function (Blueprint $table) {
            $table->id();
            $table->foreignId(PostCommentModelEnum::postId())
                ->constrained(PostModelEnum::tableName())
                ->cascadeOnUpdate()
                ->cascadeOnDelete();
            $table->text(PostCommentModelEnum::body());
            $table->foreignId(PostCommentModelEnum::createdByUserId())
                ->constrained((new User)->getTable())
                ->cascadeOnUpdate()
                ->restrictOnDelete();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists(PostCommentModelEnum::tableName());
    }
};
