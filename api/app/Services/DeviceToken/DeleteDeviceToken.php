<?php

namespace App\Services\DeviceToken;

use App\Enums\Models\DeviceTokenModelEnum;
use App\Models\DeviceToken;
use App\Models\User;

class DeleteDeviceToken
{
    /**
     * @param  array<string, mixed>  $data
     */
    public function handle(User $user, array $data): void
    {
        DeviceToken::query()
            ->where(DeviceTokenModelEnum::token(), $data[DeviceTokenModelEnum::token()])
            ->where(DeviceTokenModelEnum::userId(), $user->id)
            ->delete();
    }
}
