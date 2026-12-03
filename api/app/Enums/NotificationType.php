<?php

namespace App\Enums;

enum NotificationType: string
{
    case POST = 'post';
    case COMMENT = 'comment';
}
