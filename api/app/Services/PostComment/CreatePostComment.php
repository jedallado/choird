<?php

namespace App\Services\PostComment;

use App\Enums\Models\PostCommentModelEnum;
use App\Models\Post;
use App\Models\PostComment;
use App\Models\User;

class CreatePostComment
{
    /**
     * @param  array<string, mixed>  $data
     */
    public function handle(Post $post, User $author, array $data): PostComment
    {
        $comment = $post->comments()->create([
            PostCommentModelEnum::body() => $data[PostCommentModelEnum::body()],
            PostCommentModelEnum::createdByUserId() => $author->id,
        ]);

        return $comment->load('author');
    }
}
