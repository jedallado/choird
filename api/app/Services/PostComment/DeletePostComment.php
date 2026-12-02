<?php

namespace App\Services\PostComment;

use App\Models\PostComment;

class DeletePostComment
{
    public function handle(PostComment $comment): void
    {
        $comment->delete();
    }
}
