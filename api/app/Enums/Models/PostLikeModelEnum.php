<?php

namespace App\Enums\Models;

enum PostLikeModelEnum: string
{
    case TABLE_NAME = 'post_likes';
    case POST_ID = 'post_id';
    case USER_ID = 'user_id';
    case CREATED_AT = 'created_at';
    case UPDATED_AT = 'updated_at';

    public static function tableName(): string
    {
        return self::TABLE_NAME->value;
    }

    public static function postId(): string
    {
        return self::POST_ID->value;
    }

    public static function userId(): string
    {
        return self::USER_ID->value;
    }

    public static function createdAt(): string
    {
        return self::CREATED_AT->value;
    }

    public static function updatedAt(): string
    {
        return self::UPDATED_AT->value;
    }

    /**
     * @return list<string>
     */
    public static function fillable(): array
    {
        return [
            self::postId(),
            self::userId(),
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
