<?php

namespace App\Models;

use App\Enums\DevicePlatform;
use App\Enums\Models\DeviceTokenModelEnum;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DeviceToken extends BaseModel
{
    /**
     * Get the model enum class name.
     *
     * @return class-string<DeviceTokenModelEnum>
     */
    protected static function modelEnum(): string
    {
        return DeviceTokenModelEnum::class;
    }

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            DeviceTokenModelEnum::platform() => DevicePlatform::class,
        ];
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, DeviceTokenModelEnum::userId());
    }
}
