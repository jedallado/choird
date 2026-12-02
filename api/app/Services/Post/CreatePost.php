<?php

namespace App\Services\Post;

use App\Enums\Models\PostModelEnum;
use App\Models\Post;
use App\Models\User;

class CreatePost
{
    /**
     * @param  array<string, mixed>  $data
     */
    public function handle(User $author, array $data): Post
    {
        $data[PostModelEnum::createdByUserId()] = $author->id;

        $post = Post::create($data);

        return $post->presentFor($author, true);
    }
}
