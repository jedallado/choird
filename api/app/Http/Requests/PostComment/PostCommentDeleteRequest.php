<?php

namespace App\Http\Requests\PostComment;

use App\Enums\Models\PostCommentModelEnum;
use App\Http\Requests\BaseFormRequest;
use App\Models\Post;
use App\Models\PostComment;
use App\Models\User;

class PostCommentDeleteRequest extends BaseFormRequest
{
    public function authorize(): bool
    {
        $user = $this->user();
        $post = $this->route('post');
        $comment = $this->route('postComment');

        if (! $user instanceof User || ! $post instanceof Post || ! $comment instanceof PostComment) {
            return false;
        }

        if ((int) $comment->getAttribute(PostCommentModelEnum::postId()) !== $post->id) {
            abort(404);
        }

        return $user->canDeletePostComment($comment);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [];
    }

    /**
     * @return array<string, string>
     */
    protected function fieldMapping(): array
    {
        return PostCommentModelEnum::fieldMapping();
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [];
    }
}
