<?php

namespace App\Services\UserNotification;

use App\Enums\Models\UserNotificationModelEnum;

class NotificationSnippet
{
    public static function make(string $text): string
    {
        $text = trim((string) preg_replace('/\s+/u', ' ', $text));

        if (mb_strlen($text) <= UserNotificationModelEnum::SNIPPET_LENGTH) {
            return $text;
        }

        return rtrim(mb_substr($text, 0, UserNotificationModelEnum::SNIPPET_LENGTH - 1)).'…';
    }
}
