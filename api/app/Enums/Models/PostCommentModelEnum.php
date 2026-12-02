<?php

namespace App\Enums\Models;

enum PostCommentModelEnum: string
{
    case TABLE_NAME = 'post_comments';
    case POST_ID = 'post_id';
    case BODY = 'body';
    case CREATED_BY_USER_ID = 'created_by_user_id';
    case CREATED_AT = 'created_at';
    case UPDATED_AT = 'updated_at';
    case CLIENT_CREATED_AT = 'createdAt';

    public const BODY_MAX_LENGTH = 1000;

    public static function tableName(): string
    {
        return self::TABLE_NAME->value;
    }

    public static function postId(): string
    {
        return self::POST_ID->value;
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

    /**
     * @return list<string>
     */
    public static function fillable(): array
    {
        return [
            self::postId(),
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
