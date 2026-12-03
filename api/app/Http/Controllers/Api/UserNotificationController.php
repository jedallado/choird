<?php

namespace App\Http\Controllers\Api;

use App\Enums\Models\UserNotificationModelEnum;
use App\Http\Controllers\Controller;
use App\Http\Requests\UserNotification\UserNotificationReadRequest;
use App\Http\Resources\UserNotificationResource;
use App\Models\User;
use App\Models\UserNotification;
use App\Services\UserNotification\MarkUserNotificationRead;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class UserNotificationController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $user = $this->user($request);

        return UserNotificationResource::collection(
            UserNotification::query()
                ->where(UserNotificationModelEnum::userId(), $user->id)
                ->with('actor')
                ->orderByDesc(UserNotificationModelEnum::createdAt())
                ->orderByDesc((new UserNotification)->getQualifiedKeyName())
                ->limit(UserNotificationModelEnum::LIST_LIMIT)
                ->get()
        );
    }

    public function unreadCount(Request $request): JsonResponse
    {
        $user = $this->user($request);

        $count = UserNotification::query()
            ->where(UserNotificationModelEnum::userId(), $user->id)
            ->whereNull(UserNotificationModelEnum::readAt())
            ->count();

        return response()->json([
            'data' => [
                'count' => $count,
            ],
        ]);
    }

    public function markRead(
        UserNotificationReadRequest $request,
        UserNotification $userNotification,
        MarkUserNotificationRead $markUserNotificationRead,
    ): UserNotificationResource {
        return new UserNotificationResource($markUserNotificationRead->handle($userNotification));
    }

    private function user(Request $request): User
    {
        $user = $request->user();

        if (! $user instanceof User) {
            abort(401);
        }

        return $user;
    }
}
