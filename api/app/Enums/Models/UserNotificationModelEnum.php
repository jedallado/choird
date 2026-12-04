<?php

namespace App\Enums\Models;

enum UserNotificationModelEnum: string
{
    case TABLE_NAME = 'user_notifications';
    case USER_ID = 'user_id';
    case ACTOR_USER_ID = 'actor_user_id';
    case ACTOR_NAME = 'actor_name';
    case POST_ID = 'post_id';
    case SET_ID = 'set_id';
    case TYPE = 'type';
    case SNIPPET = 'snippet';
    case READ_AT = 'read_at';
    case CREATED_AT = 'created_at';
    case UPDATED_AT = 'updated_at';
    case CLIENT_POST_ID = 'postId';
    case CLIENT_SET_ID = 'setId';
    case CLIENT_CREATED_AT = 'createdAt';

    public const LIST_LIMIT = 50;

    public const SNIPPET_LENGTH = 140;

    public static function tableName(): string
    {
        return self::TABLE_NAME->value;
    }

    public static function userId(): string
    {
        return self::USER_ID->value;
    }

    public static function actorUserId(): string
    {
        return self::ACTOR_USER_ID->value;
    }

    public static function actorName(): string
    {
        return self::ACTOR_NAME->value;
    }

    public static function postId(): string
    {
        return self::POST_ID->value;
    }

    public static function setId(): string
    {
        return self::SET_ID->value;
    }

    public static function type(): string
    {
        return self::TYPE->value;
    }

    public static function snippet(): string
    {
        return self::SNIPPET->value;
    }

    public static function readAt(): string
    {
        return self::READ_AT->value;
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
            self::userId(),
            self::actorUserId(),
            self::actorName(),
            self::postId(),
            self::setId(),
            self::type(),
            self::snippet(),
            self::readAt(),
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
