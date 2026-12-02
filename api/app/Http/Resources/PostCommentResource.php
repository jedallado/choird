<?php

namespace App\Http\Resources;

use App\Enums\Models\PostCommentModelEnum;
use App\Enums\Models\UserModelEnum;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PostCommentResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $author = $this->author;

        return [
            'id' => $this->id,
            'body' => $this->getAttribute(PostCommentModelEnum::body()),
            'author' => $author instanceof User ? [
                'id' => $author->id,
                'name' => $author->getAttribute(UserModelEnum::fullName()),
            ] : null,
            'createdAt' => $this->getAttribute(PostCommentModelEnum::createdAt()),
        ];
    }
}
