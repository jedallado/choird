<?php

namespace App\Services\UserNotification;

use App\Enums\Models\PostCommentModelEnum;
use App\Enums\Models\PostModelEnum;
use App\Enums\Models\UserModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\NotificationType;
use App\Models\Post;
use App\Models\PostComment;
use App\Models\User;
use App\Models\UserNotification;
use Illuminate\Support\Facades\DB;

class CreateCommentUserNotifications
{
    public function __construct(private DeliverUserNotificationPush $deliverUserNotificationPush) {}

    public function handle(Post $post, PostComment $comment, User $author): void
    {
        $snippet = NotificationSnippet::make((string) $comment->getAttribute(PostCommentModelEnum::body()));
        $recipientIds = collect([
            (int) $post->getAttribute(PostModelEnum::createdByUserId()),
        ])->merge(
            $post->comments()->pluck(PostCommentModelEnum::createdByUserId())->map(fn (mixed $id): int => (int) $id)
        )->unique()->reject(fn (int $id): bool => $id === $author->id)->values();

        $notificationIds = DB::transaction(function () use ($author, $post, $recipientIds, $snippet): array {
            $ids = [];

            foreach ($recipientIds as $recipientId) {
                $notification = UserNotification::create([
                    UserNotificationModelEnum::userId() => $recipientId,
                    UserNotificationModelEnum::actorUserId() => $author->id,
                    UserNotificationModelEnum::actorName() => $author->getAttribute(UserModelEnum::fullName()),
                    UserNotificationModelEnum::postId() => $post->id,
                    UserNotificationModelEnum::type() => NotificationType::COMMENT->value,
                    UserNotificationModelEnum::snippet() => $snippet,
                ]);
                $ids[] = $notification->id;
            }

            return $ids;
        });

        $this->deliverUserNotificationPush->afterResponse($notificationIds);
    }
}
