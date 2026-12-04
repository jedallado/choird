<?php

namespace App\Http\Resources;

use App\Enums\Models\UserModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\NotificationType;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserNotificationResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $actor = $this->actor;
        $type = $this->getAttribute(UserNotificationModelEnum::type());

        return [
            'id' => $this->id,
            'type' => $type instanceof NotificationType ? $type->value : $type,
            'actor' => [
                'id' => $actor instanceof User ? $actor->id : null,
                'name' => $actor instanceof User
                    ? $actor->getAttribute(UserModelEnum::fullName())
                    : $this->getAttribute(UserNotificationModelEnum::actorName()),
            ],
            'postId' => $this->getAttribute(UserNotificationModelEnum::postId()),
            'setId' => $this->getAttribute(UserNotificationModelEnum::setId()),
            'snippet' => $this->getAttribute(UserNotificationModelEnum::snippet()),
            'read' => $this->getAttribute(UserNotificationModelEnum::readAt()) !== null,
            'createdAt' => $this->getAttribute(UserNotificationModelEnum::createdAt()),
        ];
    }
}
