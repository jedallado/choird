<?php

namespace App\Http\Requests\DeviceToken;

use App\Enums\DevicePlatform;
use App\Enums\Models\DeviceTokenModelEnum;
use App\Http\Requests\BaseFormRequest;
use App\Models\User;

class DeviceTokenPostRequest extends BaseFormRequest
{
    public function authorize(): bool
    {
        return $this->user() instanceof User;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $platforms = implode(',', array_map(
            fn (DevicePlatform $platform): string => $platform->value,
            DevicePlatform::cases(),
        ));

        return [
            DeviceTokenModelEnum::token() => 'required|string|max:'.DeviceTokenModelEnum::TOKEN_MAX_LENGTH,
            DeviceTokenModelEnum::platform() => 'required|string|in:'.$platforms,
        ];
    }

    /**
     * @return array<string, string>
     */
    protected function fieldMapping(): array
    {
        return DeviceTokenModelEnum::fieldMapping();
    }

    protected function prepareForValidation(): void
    {
        parent::prepareForValidation();

        $token = $this->input(DeviceTokenModelEnum::token());

        if (is_string($token)) {
            $this->merge([
                DeviceTokenModelEnum::token() => trim($token),
            ]);
        }
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            DeviceTokenModelEnum::token().'.required' => 'Token is required.',
            DeviceTokenModelEnum::platform().'.required' => 'Platform is required.',
            DeviceTokenModelEnum::platform().'.in' => 'Platform must be ios or android.',
        ];
    }
}
