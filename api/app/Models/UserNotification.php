<?php

namespace App\Models;

use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\NotificationType;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class UserNotification extends BaseModel
{
    /**
     * Get the model enum class name.
     *
     * @return class-string<UserNotificationModelEnum>
     */
    protected static function modelEnum(): string
    {
        return UserNotificationModelEnum::class;
    }

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            UserNotificationModelEnum::type() => NotificationType::class,
            UserNotificationModelEnum::readAt() => 'datetime',
        ];
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function recipient(): BelongsTo
    {
        return $this->belongsTo(User::class, UserNotificationModelEnum::userId());
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function actor(): BelongsTo
    {
        return $this->belongsTo(User::class, UserNotificationModelEnum::actorUserId());
    }

    /**
     * @return BelongsTo<Post, $this>
     */
    public function post(): BelongsTo
    {
        return $this->belongsTo(Post::class, UserNotificationModelEnum::postId());
    }

    /**
     * @return BelongsTo<Set, $this>
     */
    public function set(): BelongsTo
    {
        return $this->belongsTo(Set::class, UserNotificationModelEnum::setId());
    }
}
