<?php

namespace App\Services\UserNotification;

use App\Enums\Models\PostModelEnum;
use App\Enums\Models\UserModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\NotificationType;
use App\Models\Post;
use App\Models\User;
use App\Models\UserNotification;
use Illuminate\Support\Facades\DB;

class CreatePostUserNotifications
{
    public function __construct(private DeliverUserNotificationPush $deliverUserNotificationPush) {}

    public function handle(Post $post): void
    {
        $post->loadMissing('author');
        $author = $post->author;

        if (! $author instanceof User) {
            return;
        }

        $snippet = NotificationSnippet::make((string) $post->getAttribute(PostModelEnum::body()));
        $recipientIds = User::query()->whereKeyNot($author->id)->pluck('id');

        $notificationIds = DB::transaction(function () use ($author, $post, $recipientIds, $snippet): array {
            $ids = [];

            foreach ($recipientIds as $recipientId) {
                $notification = UserNotification::create([
                    UserNotificationModelEnum::userId() => $recipientId,
                    UserNotificationModelEnum::actorUserId() => $author->id,
                    UserNotificationModelEnum::actorName() => $author->getAttribute(UserModelEnum::fullName()),
                    UserNotificationModelEnum::postId() => $post->id,
                    UserNotificationModelEnum::type() => NotificationType::POST->value,
                    UserNotificationModelEnum::snippet() => $snippet,
                ]);
                $ids[] = $notification->id;
            }

            return $ids;
        });

        $this->deliverUserNotificationPush->afterResponse($notificationIds);
    }
}
