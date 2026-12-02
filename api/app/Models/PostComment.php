<?php

namespace App\Models;

use App\Enums\Models\PostCommentModelEnum;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PostComment extends BaseModel
{
    /**
     * Get the model enum class name.
     *
     * @return class-string<PostCommentModelEnum>
     */
    protected static function modelEnum(): string
    {
        return PostCommentModelEnum::class;
    }

    /**
     * @return BelongsTo<Post, $this>
     */
    public function post(): BelongsTo
    {
        return $this->belongsTo(Post::class, PostCommentModelEnum::postId());
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function author(): BelongsTo
    {
        return $this->belongsTo(User::class, PostCommentModelEnum::createdByUserId());
    }
}
