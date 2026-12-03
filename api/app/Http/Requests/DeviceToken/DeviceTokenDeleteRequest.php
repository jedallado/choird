<?php

namespace App\Http\Requests\DeviceToken;

use App\Enums\Models\DeviceTokenModelEnum;
use App\Http\Requests\BaseFormRequest;
use App\Models\User;

class DeviceTokenDeleteRequest extends BaseFormRequest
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
        return [
            DeviceTokenModelEnum::token() => 'required|string|max:'.DeviceTokenModelEnum::TOKEN_MAX_LENGTH,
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
        ];
    }
}
