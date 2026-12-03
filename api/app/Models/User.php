<?php

namespace App\Models;

use App\Enums\Models\DeviceTokenModelEnum;
use App\Enums\Models\PostCommentModelEnum;
use App\Enums\Models\PostLikeModelEnum;
use App\Enums\Models\PostModelEnum;
use App\Enums\Models\SetModelEnum;
use App\Enums\Models\SongModelEnum;
use App\Enums\Models\UserModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\UserRole;
use Database\Factories\UserFactory;
use Filament\Models\Contracts\FilamentUser;
use Filament\Panel;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable implements FilamentUser
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
    protected $fillable = [
        UserModelEnum::FIRST_NAME->value,
        UserModelEnum::LAST_NAME->value,
        UserModelEnum::EMAIL->value,
        UserModelEnum::PASSWORD->value,
        UserModelEnum::ROLE->value,
    ];

    /**
     * The attributes that should be hidden for serialization.
     *
     * @var list<string>
     */
    protected $hidden = [
        UserModelEnum::PASSWORD->value,
        UserModelEnum::REMEMBER_TOKEN->value,
    ];

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            UserModelEnum::EMAIL_VERIFIED_AT->value => 'datetime',
            UserModelEnum::PASSWORD->value => 'hashed',
            UserModelEnum::ROLE->value => UserRole::class,
        ];
    }

    protected function firstName(): Attribute
    {
        return Attribute::set(fn (?string $value): ?string => $value === null ? null : trim($value));
    }

    protected function lastName(): Attribute
    {
        return Attribute::set(function (?string $value): ?string {
            if ($value === null) {
                return null;
            }

            $value = trim($value);

            return $value === '' ? null : $value;
        });
    }

    protected function name(): Attribute
    {
        return Attribute::get(function (): string {
            $firstName = trim((string) $this->getAttribute(UserModelEnum::firstName()));
            $lastName = trim((string) $this->getAttribute(UserModelEnum::lastName()));

            return trim($firstName.' '.$lastName);
        });
    }

    public function canAccessPanel(Panel $panel): bool
    {
        return $this->canEditCatalog();
    }

    public function isAdmin(): bool
    {
        return $this->role === UserRole::ADMIN;
    }

    public function canEditCatalog(): bool
    {
        return $this->role === UserRole::ADMIN || $this->role === UserRole::MANAGER;
    }

    public function canManagePost(Post $post): bool
    {
        return $this->canEditCatalog()
            && (int) $post->getAttribute(PostModelEnum::createdByUserId()) === $this->id;
    }

    public function canDeletePostComment(PostComment $comment): bool
    {
        return $this->isAdmin()
            || (int) $comment->getAttribute(PostCommentModelEnum::createdByUserId()) === $this->id;
    }

    public function isLastAdmin(): bool
    {
        if (! $this->isAdmin()) {
            return false;
        }

        return static::query()
            ->where(UserModelEnum::role(), UserRole::ADMIN->value)
            ->count() === 1;
    }

    /**
     * @return HasMany<Set, $this>
     */
    public function sets(): HasMany
    {
        return $this->hasMany(Set::class, SetModelEnum::createdByUserId());
    }

    /**
     * @return HasMany<Song, $this>
     */
    public function songs(): HasMany
    {
        return $this->hasMany(Song::class, SongModelEnum::createdByUserId());
    }

    /**
     * @return HasMany<Post, $this>
     */
    public function posts(): HasMany
    {
        return $this->hasMany(Post::class, PostModelEnum::createdByUserId());
    }

    /**
     * @return HasMany<PostComment, $this>
     */
    public function postComments(): HasMany
    {
        return $this->hasMany(PostComment::class, PostCommentModelEnum::createdByUserId());
    }

    /**
     * @return HasMany<PostLike, $this>
     */
    public function postLikes(): HasMany
    {
        return $this->hasMany(PostLike::class, PostLikeModelEnum::userId());
    }

    /**
     * @return HasMany<UserNotification, $this>
     */
    public function userNotifications(): HasMany
    {
        return $this->hasMany(UserNotification::class, UserNotificationModelEnum::userId());
    }

    /**
     * @return HasMany<DeviceToken, $this>
     */
    public function deviceTokens(): HasMany
    {
        return $this->hasMany(DeviceToken::class, DeviceTokenModelEnum::userId());
    }
}
