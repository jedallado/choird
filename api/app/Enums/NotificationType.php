<?php

namespace App\Enums;

enum NotificationType: string
{
    case POST = 'post';
    case COMMENT = 'comment';
    case SET_CREATED = 'set_created';
    case SET_UPDATED = 'set_updated';
}
