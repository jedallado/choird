<?php

namespace App\Models;

use App\Enums\Models\PostCommentModelEnum;
use App\Enums\Models\PostLikeModelEnum;
use App\Enums\Models\PostModelEnum;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Post extends BaseModel
{
    /**
     * Get the model enum class name.
     *
     * @return class-string<PostModelEnum>
     */
    protected static function modelEnum(): string
    {
        return PostModelEnum::class;
    }

    /**
     * @param  Builder<Post>  $query
     * @return Builder<Post>
     */
    public function scopePresentedFor(Builder $query, User $viewer): Builder
    {
        return $query
            ->with('author')
            ->withCount([
                'likes as '.PostModelEnum::likeCount(),
                'comments as '.PostModelEnum::commentCount(),
            ])
            ->withExists([
                'likes as '.PostModelEnum::likedByMe() => function (Builder $likes) use ($viewer): void {
                    $likes->where(PostLikeModelEnum::userId(), $viewer->id);
                },
            ]);
    }

    public function presentFor(User $viewer, bool $withComments = false): static
    {
        $relations = ['author'];

        if ($withComments) {
            $relations[] = 'comments.author';
        }

        $this->load($relations);
        $this->loadCount([
            'likes as '.PostModelEnum::likeCount(),
            'comments as '.PostModelEnum::commentCount(),
        ]);
        $this->loadExists([
            'likes as '.PostModelEnum::likedByMe() => function (Builder $likes) use ($viewer): void {
                $likes->where(PostLikeModelEnum::userId(), $viewer->id);
            },
        ]);

        return $this;
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function author(): BelongsTo
    {
        return $this->belongsTo(User::class, PostModelEnum::createdByUserId());
    }

    /**
     * @return HasMany<PostComment, $this>
     */
    public function comments(): HasMany
    {
        $relation = $this->hasMany(PostComment::class, PostCommentModelEnum::postId());

        return $relation
            ->orderByDesc(PostCommentModelEnum::createdAt())
            ->orderByDesc($relation->getRelated()->getQualifiedKeyName());
    }

    /**
     * @return HasMany<PostLike, $this>
     */
    public function likes(): HasMany
    {
        return $this->hasMany(PostLike::class, PostLikeModelEnum::postId());
    }
}
