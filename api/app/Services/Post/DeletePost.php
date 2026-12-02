<?php

namespace App\Services\Post;

use App\Models\Post;

class DeletePost
{
    public function handle(Post $post): void
    {
        $post->delete();
    }
}
