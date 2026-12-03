<?php

namespace App\Services\UserNotification;

class DeliverUserNotificationPush
{
    /**
     * @param  list<int>  $notificationIds
     */
    public function afterResponse(array $notificationIds): void
    {
        if ($notificationIds === []) {
            return;
        }

        app()->terminating(function () use ($notificationIds): void {
            $sender = app(SendUserNotificationPush::class);

            foreach ($notificationIds as $notificationId) {
                $sender->handle($notificationId);
            }
        });
    }
}
