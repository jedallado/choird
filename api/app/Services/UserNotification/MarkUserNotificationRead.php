<?php

namespace App\Services\UserNotification;

use App\Enums\Models\UserNotificationModelEnum;
use App\Models\UserNotification;

class MarkUserNotificationRead
{
    public function handle(UserNotification $notification): UserNotification
    {
        if ($notification->getAttribute(UserNotificationModelEnum::readAt()) === null) {
            $notification->setAttribute(UserNotificationModelEnum::readAt(), now());
            $notification->save();
        }

        return $notification->load('actor');
    }
}
