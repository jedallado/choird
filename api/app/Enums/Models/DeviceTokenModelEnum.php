<?php

namespace App\Enums\Models;

enum DeviceTokenModelEnum: string
{
    case TABLE_NAME = 'device_tokens';
    case USER_ID = 'user_id';
    case TOKEN = 'token';
    case PLATFORM = 'platform';
    case CREATED_AT = 'created_at';
    case UPDATED_AT = 'updated_at';

    public const TOKEN_MAX_LENGTH = 512;

    public static function tableName(): string
    {
        return self::TABLE_NAME->value;
    }

    public static function userId(): string
    {
        return self::USER_ID->value;
    }

    public static function token(): string
    {
        return self::TOKEN->value;
    }

    public static function platform(): string
    {
        return self::PLATFORM->value;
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
            self::token(),
            self::platform(),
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
