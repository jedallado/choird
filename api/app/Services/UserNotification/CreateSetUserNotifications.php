<?php

namespace App\Services\UserNotification;

use App\Enums\Models\SetModelEnum;
use App\Enums\Models\UserModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\NotificationType;
use App\Models\Set;
use App\Models\User;
use App\Models\UserNotification;
use Illuminate\Support\Facades\DB;

class CreateSetUserNotifications
{
    public function __construct(private DeliverUserNotificationPush $deliverUserNotificationPush) {}

    public function handle(Set $set, User $actor, NotificationType $type): void
    {
        $name = trim((string) $set->getAttribute(SetModelEnum::name()));
        $snippet = NotificationSnippet::make($name !== '' ? $name : 'Untitled set');
        $recipientIds = User::query()->whereKeyNot($actor->id)->pluck('id');

        $notificationIds = DB::transaction(function () use ($actor, $recipientIds, $set, $snippet, $type): array {
            $ids = [];

            foreach ($recipientIds as $recipientId) {
                $notification = UserNotification::create([
                    UserNotificationModelEnum::userId() => $recipientId,
                    UserNotificationModelEnum::actorUserId() => $actor->id,
                    UserNotificationModelEnum::actorName() => $actor->getAttribute(UserModelEnum::fullName()),
                    UserNotificationModelEnum::setId() => $set->id,
                    UserNotificationModelEnum::type() => $type->value,
                    UserNotificationModelEnum::snippet() => $snippet,
                ]);
                $ids[] = $notification->id;
            }

            return $ids;
        });

        $this->deliverUserNotificationPush->afterResponse($notificationIds);
    }
}
