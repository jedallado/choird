<?php

namespace App\Services\PostLike;

use App\Enums\Models\PostLikeModelEnum;
use App\Models\Post;
use App\Models\PostLike;
use App\Models\User;

class CreatePostLike
{
    public function handle(Post $post, User $user): Post
    {
        PostLike::query()->firstOrCreate([
            PostLikeModelEnum::postId() => $post->id,
            PostLikeModelEnum::userId() => $user->id,
        ]);

        return $post->presentFor($user);
    }
}
