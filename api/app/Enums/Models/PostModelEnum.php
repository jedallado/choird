<?php

namespace App\Enums\Models;

enum PostModelEnum: string
{
    case TABLE_NAME = 'posts';
    case BODY = 'body';
    case CREATED_BY_USER_ID = 'created_by_user_id';
    case CREATED_AT = 'created_at';
    case UPDATED_AT = 'updated_at';
    case LIKE_COUNT = 'like_count';
    case COMMENT_COUNT = 'comment_count';
    case LIKED_BY_ME = 'liked_by_me';
    case CLIENT_CREATED_AT = 'createdAt';
    case CLIENT_UPDATED_AT = 'updatedAt';

    public const FEED_LIMIT = 20;

    public const BODY_MAX_LENGTH = 5000;

    public static function tableName(): string
    {
        return self::TABLE_NAME->value;
    }

    public static function body(): string
    {
        return self::BODY->value;
    }

    public static function createdByUserId(): string
    {
        return self::CREATED_BY_USER_ID->value;
    }

    public static function createdAt(): string
    {
        return self::CREATED_AT->value;
    }

    public static function updatedAt(): string
    {
        return self::UPDATED_AT->value;
    }

    public static function likeCount(): string
    {
        return self::LIKE_COUNT->value;
    }

    public static function commentCount(): string
    {
        return self::COMMENT_COUNT->value;
    }

    public static function likedByMe(): string
    {
        return self::LIKED_BY_ME->value;
    }

    /**
     * @return list<string>
     */
    public static function fillable(): array
    {
        return [
            self::body(),
            self::createdByUserId(),
        ];
    }

    /**
     * @return array<string, string>
     */
    public static function fieldMapping(): array
    {
        return [];
    }
}
