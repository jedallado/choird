<?php

namespace App\Http\Resources;

use App\Enums\Models\PostModelEnum;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PostLikeResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'likeCount' => (int) $this->getAttribute(PostModelEnum::likeCount()),
            'likedByMe' => (bool) (int) $this->getAttribute(PostModelEnum::likedByMe()),
        ];
    }
}
