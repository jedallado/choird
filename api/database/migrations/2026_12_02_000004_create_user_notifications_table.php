<?php

use App\Enums\Models\PostModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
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
        Schema::create(UserNotificationModelEnum::tableName(), function (Blueprint $table) {
            $table->id();
            $table->foreignId(UserNotificationModelEnum::userId())
                ->constrained((new User)->getTable())
                ->cascadeOnUpdate()
                ->cascadeOnDelete();
            $table->foreignId(UserNotificationModelEnum::actorUserId())
                ->nullable()
                ->constrained((new User)->getTable())
                ->cascadeOnUpdate()
                ->nullOnDelete();
            $table->string(UserNotificationModelEnum::actorName());
            $table->foreignId(UserNotificationModelEnum::postId())
                ->nullable()
                ->constrained(PostModelEnum::tableName())
                ->cascadeOnUpdate()
                ->nullOnDelete();
            $table->string(UserNotificationModelEnum::type());
            $table->string(UserNotificationModelEnum::snippet(), UserNotificationModelEnum::SNIPPET_LENGTH);
            $table->timestamp(UserNotificationModelEnum::readAt())->nullable();
            $table->timestamps();

            $table->index([
                UserNotificationModelEnum::userId(),
                UserNotificationModelEnum::createdAt(),
            ]);
            $table->index([
                UserNotificationModelEnum::userId(),
                UserNotificationModelEnum::readAt(),
            ]);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists(UserNotificationModelEnum::tableName());
    }
};
