<?php

namespace App\Http\Controllers\Api;

use App\Enums\Models\PostModelEnum;
use App\Http\Controllers\Controller;
use App\Http\Requests\Post\PostDeleteRequest;
use App\Http\Requests\Post\PostPostRequest;
use App\Http\Requests\Post\PostPutRequest;
use App\Http\Resources\PostResource;
use App\Models\Post;
use App\Models\User;
use App\Services\Post\CreatePost;
use App\Services\Post\DeletePost;
use App\Services\Post\UpdatePost;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

class PostController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $user = $this->user($request);

        return PostResource::collection(
            Post::query()
                ->presentedFor($user)
                ->orderByDesc(PostModelEnum::createdAt())
                ->orderByDesc((new Post)->getQualifiedKeyName())
                ->limit(PostModelEnum::FEED_LIMIT)
                ->get()
        );
    }

    public function store(PostPostRequest $request, CreatePost $createPost): PostResource
    {
        $post = $createPost->handle($this->user($request), $request->validated());

        return new PostResource($post);
    }

    public function show(Request $request, Post $post): PostResource
    {
        return new PostResource($post->presentFor($this->user($request), true));
    }

    public function update(PostPutRequest $request, Post $post, UpdatePost $updatePost): PostResource
    {
        $post = $updatePost->handle($post, $this->user($request), $request->validated());

        return new PostResource($post);
    }

    public function destroy(PostDeleteRequest $request, Post $post, DeletePost $deletePost): Response
    {
        $deletePost->handle($post);

        return response()->noContent();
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
