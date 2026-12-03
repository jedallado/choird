<?php

namespace App\Services\Post;

use App\Enums\Models\PostModelEnum;
use App\Models\Post;
use App\Models\User;
use App\Services\UserNotification\CreatePostUserNotifications;

class CreatePost
{
    public function __construct(private CreatePostUserNotifications $createPostUserNotifications) {}

    /**
     * @param  array<string, mixed>  $data
     */
    public function handle(User $author, array $data): Post
    {
        $data[PostModelEnum::createdByUserId()] = $author->id;

        $post = Post::create($data);
        $post = $post->presentFor($author, true);
        $this->createPostUserNotifications->handle($post);

        return $post;
    }
}
