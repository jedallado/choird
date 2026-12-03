<?php

use App\Enums\Models\DeviceTokenModelEnum;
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
        Schema::create(DeviceTokenModelEnum::tableName(), function (Blueprint $table) {
            $table->id();
            $table->foreignId(DeviceTokenModelEnum::userId())
                ->constrained((new User)->getTable())
                ->cascadeOnUpdate()
                ->cascadeOnDelete();
            $table->string(DeviceTokenModelEnum::token(), DeviceTokenModelEnum::TOKEN_MAX_LENGTH)->unique();
            $table->string(DeviceTokenModelEnum::platform());
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists(DeviceTokenModelEnum::tableName());
    }
};
