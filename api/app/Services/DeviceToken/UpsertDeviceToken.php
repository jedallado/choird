<?php

namespace App\Services\DeviceToken;

use App\Enums\Models\DeviceTokenModelEnum;
use App\Models\DeviceToken;
use App\Models\User;

class UpsertDeviceToken
{
    /**
     * @param  array<string, mixed>  $data
     */
    public function handle(User $user, array $data): DeviceToken
    {
        $token = DeviceToken::query()
            ->where(DeviceTokenModelEnum::token(), $data[DeviceTokenModelEnum::token()])
            ->first();

        if ($token instanceof DeviceToken) {
            $token->fill([
                DeviceTokenModelEnum::userId() => $user->id,
                DeviceTokenModelEnum::platform() => $data[DeviceTokenModelEnum::platform()],
            ]);
            $token->save();

            return $token;
        }

        return DeviceToken::create([
            DeviceTokenModelEnum::userId() => $user->id,
            DeviceTokenModelEnum::token() => $data[DeviceTokenModelEnum::token()],
            DeviceTokenModelEnum::platform() => $data[DeviceTokenModelEnum::platform()],
        ]);
    }
}
