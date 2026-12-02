<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PostLikeResource;
use App\Models\Post;
use App\Models\User;
use App\Services\PostLike\CreatePostLike;
use App\Services\PostLike\DeletePostLike;
use Illuminate\Http\Request;

class PostLikeController extends Controller
{
    public function store(Request $request, Post $post, CreatePostLike $createPostLike): PostLikeResource
    {
        return new PostLikeResource($createPostLike->handle($post, $this->user($request)));
    }

    public function destroy(Request $request, Post $post, DeletePostLike $deletePostLike): PostLikeResource
    {
        return new PostLikeResource($deletePostLike->handle($post, $this->user($request)));
    }

    private function user(Request $request): User
    {
        $user = $request->user();

        if (! $user instanceof User) {
            abort(401);
        }

        return $user;
    }
}
