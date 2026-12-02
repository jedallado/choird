<?php

namespace App\Http\Requests\Post;

use App\Enums\Models\PostModelEnum;
use App\Http\Requests\BaseFormRequest;
use App\Models\Post;
use App\Models\User;

class PostPutRequest extends BaseFormRequest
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
        return [
            PostModelEnum::body() => 'required|string|max:'.PostModelEnum::BODY_MAX_LENGTH,
        ];
    }

    /**
     * @return array<string, string>
     */
    protected function fieldMapping(): array
    {
        return PostModelEnum::fieldMapping();
    }

    protected function prepareForValidation(): void
    {
        parent::prepareForValidation();

        $body = $this->input(PostModelEnum::body());

        if (is_string($body)) {
            $this->merge([
                PostModelEnum::body() => trim($body),
            ]);
        }
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            PostModelEnum::body().'.required' => 'Body is required.',
            PostModelEnum::body().'.max' => 'Body may not be greater than '.PostModelEnum::BODY_MAX_LENGTH.' characters.',
        ];
    }
}
