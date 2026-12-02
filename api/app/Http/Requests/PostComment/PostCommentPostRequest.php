<?php

namespace App\Http\Requests\PostComment;

use App\Enums\Models\PostCommentModelEnum;
use App\Http\Requests\BaseFormRequest;
use App\Models\User;

class PostCommentPostRequest extends BaseFormRequest
{
    public function authorize(): bool
    {
        return $this->user() instanceof User;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            PostCommentModelEnum::body() => 'required|string|max:'.PostCommentModelEnum::BODY_MAX_LENGTH,
        ];
    }

    /**
     * @return array<string, string>
     */
    protected function fieldMapping(): array
    {
        return PostCommentModelEnum::fieldMapping();
    }

    protected function prepareForValidation(): void
    {
        parent::prepareForValidation();

        $body = $this->input(PostCommentModelEnum::body());

        if (is_string($body)) {
            $this->merge([
                PostCommentModelEnum::body() => trim($body),
            ]);
        }
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            PostCommentModelEnum::body().'.required' => 'Comment is required.',
            PostCommentModelEnum::body().'.max' => 'Comment may not be greater than '.PostCommentModelEnum::BODY_MAX_LENGTH.' characters.',
        ];
    }
}
