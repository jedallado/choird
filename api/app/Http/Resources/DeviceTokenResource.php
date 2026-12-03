<?php

namespace App\Http\Resources;

use App\Enums\DevicePlatform;
use App\Enums\Models\DeviceTokenModelEnum;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DeviceTokenResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $platform = $this->getAttribute(DeviceTokenModelEnum::platform());

        return [
            'token' => $this->getAttribute(DeviceTokenModelEnum::token()),
            'platform' => $platform instanceof DevicePlatform ? $platform->value : $platform,
        ];
    }
}
