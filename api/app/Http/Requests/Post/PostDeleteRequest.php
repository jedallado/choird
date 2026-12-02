<?php

namespace App\Http\Requests\Post;

use App\Enums\Models\PostModelEnum;
use App\Http\Requests\BaseFormRequest;
use App\Models\Post;
use App\Models\User;

class PostDeleteRequest extends BaseFormRequest
{
    public function authorize(): bool
    {
        $user = $this->user();
        $post = $this->route('post');

        return $user instanceof User
            && $post instanceof Post
            && $user->canManagePost($post);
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
        return PostModelEnum::fieldMapping();
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [];
    }
}
