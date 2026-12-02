<?php

namespace App\Services\PostLike;

use App\Enums\Models\PostLikeModelEnum;
use App\Models\Post;
use App\Models\PostLike;
use App\Models\User;

class DeletePostLike
{
    public function handle(Post $post, User $user): Post
    {
        PostLike::query()
            ->where(PostLikeModelEnum::postId(), $post->id)
            ->where(PostLikeModelEnum::userId(), $user->id)
            ->delete();

        return $post->presentFor($user);
    }
}
