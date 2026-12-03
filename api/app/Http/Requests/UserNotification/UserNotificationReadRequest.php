<?php

namespace App\Http\Requests\UserNotification;

use App\Enums\Models\UserNotificationModelEnum;
use App\Http\Requests\BaseFormRequest;
use App\Models\User;
use App\Models\UserNotification;

class UserNotificationReadRequest extends BaseFormRequest
{
    public function authorize(): bool
    {
        $user = $this->user();
        $notification = $this->route('userNotification');

        return $user instanceof User
            && $notification instanceof UserNotification
            && (int) $notification->getAttribute(UserNotificationModelEnum::userId()) === $user->id;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [];
    }

    /**
     * @return array<string, string>
     */
    protected function fieldMapping(): array
    {
        return UserNotificationModelEnum::fieldMapping();
    }
}
