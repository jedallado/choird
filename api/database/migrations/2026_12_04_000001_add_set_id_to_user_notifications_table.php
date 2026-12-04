<?php

use App\Enums\Models\SetModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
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
        Schema::table(UserNotificationModelEnum::tableName(), function (Blueprint $table) {
            $table->foreignId(UserNotificationModelEnum::setId())
                ->nullable()
                ->after(UserNotificationModelEnum::postId())
                ->constrained(SetModelEnum::tableName())
                ->cascadeOnUpdate()
                ->nullOnDelete();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table(UserNotificationModelEnum::tableName(), function (Blueprint $table) {
            $table->dropConstrainedForeignId(UserNotificationModelEnum::setId());
        });
    }
};
