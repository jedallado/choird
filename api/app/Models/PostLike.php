<?php

namespace App\Models;

use App\Enums\Models\PostLikeModelEnum;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PostLike extends BaseModel
{
    /**
     * Get the model enum class name.
     *
     * @return class-string<PostLikeModelEnum>
     */
    protected static function modelEnum(): string
    {
        return PostLikeModelEnum::class;
    }

    /**
     * @return BelongsTo<Post, $this>
     */
    public function post(): BelongsTo
    {
        return $this->belongsTo(Post::class, PostLikeModelEnum::postId());
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, PostLikeModelEnum::userId());
    }
}
