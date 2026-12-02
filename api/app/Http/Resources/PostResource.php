<?php

namespace App\Http\Resources;

use App\Enums\Models\PostModelEnum;
use App\Enums\Models\UserModelEnum;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PostResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $author = $this->author;

        return [
            'id' => $this->id,
            'body' => $this->getAttribute(PostModelEnum::body()),
            'author' => $author instanceof User ? [
                'id' => $author->id,
                'name' => $author->getAttribute(UserModelEnum::fullName()),
            ] : null,
            'likeCount' => (int) $this->getAttribute(PostModelEnum::likeCount()),
            'likedByMe' => (bool) (int) $this->getAttribute(PostModelEnum::likedByMe()),
            'commentCount' => (int) $this->getAttribute(PostModelEnum::commentCount()),
            'comments' => $this->whenLoaded('comments', function () use ($request): array {
                return PostCommentResource::collection($this->comments)->toArray($request);
            }),
            'createdAt' => $this->getAttribute(PostModelEnum::createdAt()),
            'updatedAt' => $this->getAttribute(PostModelEnum::updatedAt()),
        ];
    }
}
