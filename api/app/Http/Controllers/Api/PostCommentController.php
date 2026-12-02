<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\PostComment\PostCommentDeleteRequest;
use App\Http\Requests\PostComment\PostCommentPostRequest;
use App\Http\Resources\PostCommentResource;
use App\Models\Post;
use App\Models\PostComment;
use App\Models\User;
use App\Services\PostComment\CreatePostComment;
use App\Services\PostComment\DeletePostComment;
use Illuminate\Http\Response;

class PostCommentController extends Controller
{
    public function store(PostCommentPostRequest $request, Post $post, CreatePostComment $createPostComment): PostCommentResource
    {
        $user = $request->user();

        if (! $user instanceof User) {
            abort(401);
        }

        $comment = $createPostComment->handle($post, $user, $request->validated());

        return new PostCommentResource($comment);
    }

    public function destroy(PostCommentDeleteRequest $request, Post $post, PostComment $postComment, DeletePostComment $deletePostComment): Response
    {
        $deletePostComment->handle($postComment);

        return response()->noContent();
    }
}
