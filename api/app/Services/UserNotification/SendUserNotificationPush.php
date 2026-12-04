<?php

namespace App\Services\UserNotification;

use App\Enums\Models\DeviceTokenModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\NotificationType;
use App\Models\DeviceToken;
use App\Models\UserNotification;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

class SendUserNotificationPush
{
    public function handle(int $notificationId): void
    {
        try {
            $notification = UserNotification::query()->find($notificationId);

            if (! $notification instanceof UserNotification) {
                return;
            }

            $credentials = $this->credentials();

            if ($credentials === null) {
                return;
            }

            $tokens = DeviceToken::query()
                ->where(DeviceTokenModelEnum::userId(), $notification->getAttribute(UserNotificationModelEnum::userId()))
                ->get();

            if ($tokens->isEmpty()) {
                return;
            }

            $accessToken = $this->accessToken($credentials);

            if ($accessToken === null) {
                return;
            }

            $unreadCount = UserNotification::query()
                ->where(UserNotificationModelEnum::userId(), $notification->getAttribute(UserNotificationModelEnum::userId()))
                ->whereNull(UserNotificationModelEnum::readAt())
                ->count();

            foreach ($tokens as $deviceToken) {
                $this->send($credentials, $accessToken, $deviceToken, $notification, $unreadCount);
            }
        } catch (Throwable $exception) {
            Log::warning('Push notification was not sent.', [
                'notification' => $notificationId,
                'message' => $exception->getMessage(),
            ]);
        }
    }

    /**
     * @param  array<string, mixed>  $credentials
     */
    private function send(
        array $credentials,
        string $accessToken,
        DeviceToken $deviceToken,
        UserNotification $notification,
        int $unreadCount,
    ): void {
        $projectId = $credentials['project_id'] ?? null;
        $token = $deviceToken->getAttribute(DeviceTokenModelEnum::token());

        if (! is_string($projectId) || $projectId === '' || ! is_string($token) || $token === '') {
            return;
        }

        $type = $notification->getAttribute(UserNotificationModelEnum::type());
        $typeValue = $type instanceof NotificationType ? $type->value : (string) $type;
        $snippet = (string) $notification->getAttribute(UserNotificationModelEnum::snippet());
        $postId = $notification->getAttribute(UserNotificationModelEnum::postId());
        $setId = $notification->getAttribute(UserNotificationModelEnum::setId());
        $isSet = $typeValue === NotificationType::SET_CREATED->value
            || $typeValue === NotificationType::SET_UPDATED->value;
        $title = (string) $notification->getAttribute(UserNotificationModelEnum::actorName());
        $body = $this->body($typeValue, $snippet);

        $response = Http::timeout(10)
            ->withToken($accessToken)
            ->post('https://fcm.googleapis.com/v1/projects/'.$projectId.'/messages:send', [
                'message' => [
                    'token' => $token,
                    'notification' => [
                        'title' => $title,
                        'body' => $body,
                    ],
                    'data' => [
                        'postId' => $postId === null ? '' : (string) $postId,
                        'setId' => $setId === null ? '' : (string) $setId,
                        'notificationId' => (string) $notification->id,
                        'type' => $typeValue,
                    ],
                    'android' => [
                        'priority' => 'HIGH',
                        'notification' => [
                            'channel_id' => $isSet ? 'sets' : 'posts',
                            'notification_count' => $unreadCount,
                        ],
                    ],
                    'apns' => [
                        'headers' => [
                            'apns-push-type' => 'alert',
                            'apns-priority' => '10',
                        ],
                        'payload' => [
                            'aps' => [
                                'alert' => [
                                    'title' => $title,
                                    'body' => $body,
                                ],
                                'badge' => $unreadCount,
                                'sound' => 'default',
                            ],
                        ],
                    ],
                ],
            ]);

        if ($response->successful()) {
            return;
        }

        $errorCode = (string) $response->json('error.details.0.errorCode');

        if ($response->status() === 404 || $errorCode === 'UNREGISTERED') {
            $deviceToken->delete();
        }

        Log::warning('Push notification was not sent.', [
            'notification' => $notification->id,
            'status' => $response->status(),
        ]);
    }

    private function body(string $typeValue, string $snippet): string
    {
        return match ($typeValue) {
            NotificationType::POST->value => 'Posted: '.$snippet,
            NotificationType::SET_CREATED->value => 'Created a set: '.$snippet,
            NotificationType::SET_UPDATED->value => 'Updated a set: '.$snippet,
            default => $snippet,
        };
    }

    /**
     * @return array<string, mixed>|null
     */
    private function credentials(): ?array
    {
        $value = config('services.firebase.credentials');

        if (! is_string($value) || trim($value) === '') {
            return null;
        }

        $value = trim($value);
        $decoded = str_starts_with($value, '{')
            ? json_decode($value, true)
            : (is_file($value) ? json_decode((string) file_get_contents($value), true) : null);

        if (! is_array($decoded) || ! isset($decoded['client_email'], $decoded['private_key'], $decoded['project_id'])) {
            return null;
        }

        return $decoded;
    }

    /**
     * @param  array<string, mixed>  $credentials
     */
    private function accessToken(array $credentials): ?string
    {
        $cacheKey = 'firebase.messaging.access_token.'.hash('sha256', (string) $credentials['client_email']);
        $cached = Cache::get($cacheKey);

        if (is_string($cached) && $cached !== '') {
            return $cached;
        }

        $now = time();
        $header = $this->base64Url((string) json_encode(['alg' => 'RS256', 'typ' => 'JWT']));
        $claim = $this->base64Url((string) json_encode([
            'iss' => $credentials['client_email'],
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => 'https://oauth2.googleapis.com/token',
            'iat' => $now,
            'exp' => $now + 3600,
        ]));
        $input = $header.'.'.$claim;
        $signed = openssl_sign($input, $signature, (string) $credentials['private_key'], OPENSSL_ALGO_SHA256);

        if (! $signed) {
            return null;
        }

        $response = Http::asForm()->timeout(10)->post('https://oauth2.googleapis.com/token', [
            'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            'assertion' => $input.'.'.$this->base64Url($signature),
        ]);
        $token = $response->json('access_token');

        if (! is_string($token) || $token === '') {
            Log::warning('Firebase messaging credentials were rejected.');

            return null;
        }

        Cache::put($cacheKey, $token, now()->addMinutes(50));

        return $token;
    }

    private function base64Url(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}
