<?php

namespace App\Services\Post;

use App\Enums\Models\PostModelEnum;
use App\Models\Post;
use App\Models\User;
use Carbon\CarbonInterface;

class UpdatePost
{
    /**
     * @param  array<string, mixed>  $data
     */
    public function handle(Post $post, User $editor, array $data): Post
    {
        $body = $data[PostModelEnum::body()] ?? null;

        if (! is_string($body) || $body === $post->getAttribute(PostModelEnum::body())) {
            return $post->presentFor($editor, true);
        }

        $post->update([
            PostModelEnum::body() => $body,
        ]);

        $post->refresh();

        $createdAt = $post->getAttribute(PostModelEnum::createdAt());
        $updatedAt = $post->getAttribute(PostModelEnum::updatedAt());

        if ($createdAt instanceof CarbonInterface && $updatedAt instanceof CarbonInterface && ! $updatedAt->greaterThan($createdAt)) {
            $post->setAttribute(PostModelEnum::updatedAt(), $createdAt->copy()->addSecond());
            $post->saveQuietly();
        }

        return $post->presentFor($editor, true);
    }
}
