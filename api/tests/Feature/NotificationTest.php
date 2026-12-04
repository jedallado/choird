<?php

namespace Tests\Feature;

use App\Enums\Models\DeviceTokenModelEnum;
use App\Enums\Models\PostModelEnum;
use App\Enums\Models\SetModelEnum;
use App\Enums\Models\SongModelEnum;
use App\Enums\Models\UserModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\NotificationType;
use App\Models\DeviceToken;
use App\Models\Post;
use App\Models\Song;
use App\Models\User;
use App\Models\UserNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class NotificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_guests_cannot_read_notifications_or_register_a_device(): void
    {
        $this->getJson('/api/notifications')->assertUnauthorized();
        $this->getJson('/api/notifications/unread-count')->assertUnauthorized();
        $this->postJson('/api/device-tokens', [
            'token' => 'abc',
            'platform' => 'ios',
        ])->assertUnauthorized();
    }

    public function test_a_new_post_notifies_every_other_user_and_can_be_marked_read(): void
    {
        $author = User::factory()->manager()->create([
            UserModelEnum::firstName() => 'Ada',
            UserModelEnum::lastName() => 'Lovelace',
        ]);
        $member = User::factory()->create([
            UserModelEnum::firstName() => 'Grace',
            UserModelEnum::lastName() => 'Hopper',
        ]);
        $other = User::factory()->create();

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->postJson('/api/posts', [
                'body' => "Rehearsal\n\nat seven",
            ])
            ->assertCreated();

        $this->assertDatabaseCount(UserNotificationModelEnum::tableName(), 2);
        $this->assertDatabaseMissing(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $author->id,
        ]);

        $response = $this->withBearer($member->createToken('api')->plainTextToken)
            ->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.type', NotificationType::POST->value)
            ->assertJsonPath('data.0.actor.name', 'Ada Lovelace')
            ->assertJsonPath('data.0.actor.id', $author->id)
            ->assertJsonPath('data.0.snippet', 'Rehearsal at seven')
            ->assertJsonPath('data.0.read', false)
            ->assertJsonMissingPath('data.0.actor.email');

        $notificationId = $response->json('data.0.id');
        $postId = $response->json('data.0.postId');

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->getJson('/api/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('data.count', 1);

        $this->withBearer($other->createToken('api')->plainTextToken)
            ->postJson('/api/notifications/'.$notificationId.'/read')
            ->assertForbidden();

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->postJson('/api/notifications/'.$notificationId.'/read')
            ->assertOk()
            ->assertJsonPath('data.read', true);

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->getJson('/api/notifications/unread-count')
            ->assertJsonPath('data.count', 0);

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->deleteJson('/api/posts/'.$postId)
            ->assertNoContent();

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonPath('data.0.postId', null)
            ->assertJsonPath('data.0.snippet', 'Rehearsal at seven');

        $this->assertModelExists($member);
    }

    public function test_a_comment_notifies_the_author_and_earlier_commenters(): void
    {
        $author = User::factory()->manager()->create([
            UserModelEnum::firstName() => 'Ada',
            UserModelEnum::lastName() => 'Lovelace',
        ]);
        $first = User::factory()->create();
        $second = User::factory()->create();

        $postId = $this->withBearer($author->createToken('api')->plainTextToken)
            ->postJson('/api/posts', ['body' => 'Call time is 6.'])
            ->assertCreated()
            ->json('data.id');

        $this->withBearer($first->createToken('api')->plainTextToken)
            ->postJson('/api/posts/'.$postId.'/comments', ['body' => 'I can bring stands.'])
            ->assertCreated();

        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $author->id,
            UserNotificationModelEnum::type() => NotificationType::COMMENT->value,
            UserNotificationModelEnum::snippet() => 'I can bring stands.',
            UserNotificationModelEnum::actorUserId() => $first->id,
        ]);
        $this->assertDatabaseMissing(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $first->id,
            UserNotificationModelEnum::type() => NotificationType::COMMENT->value,
        ]);

        $this->withBearer($second->createToken('api')->plainTextToken)
            ->postJson('/api/posts/'.$postId.'/comments', ['body' => 'Same here.'])
            ->assertCreated();

        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $author->id,
            UserNotificationModelEnum::type() => NotificationType::COMMENT->value,
            UserNotificationModelEnum::snippet() => 'Same here.',
        ]);
        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $first->id,
            UserNotificationModelEnum::type() => NotificationType::COMMENT->value,
            UserNotificationModelEnum::snippet() => 'Same here.',
        ]);
        $this->assertDatabaseMissing(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $second->id,
            UserNotificationModelEnum::type() => NotificationType::COMMENT->value,
        ]);

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->postJson('/api/posts/'.$postId.'/comments', ['body' => 'Thank you.'])
            ->assertCreated();

        $this->assertDatabaseMissing(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $author->id,
            UserNotificationModelEnum::snippet() => 'Thank you.',
        ]);
        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $first->id,
            UserNotificationModelEnum::snippet() => 'Thank you.',
        ]);
        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $second->id,
            UserNotificationModelEnum::snippet() => 'Thank you.',
        ]);
    }

    public function test_a_like_does_not_notify_anyone(): void
    {
        $author = User::factory()->manager()->create();
        $member = User::factory()->create();

        $postId = $this->withBearer($author->createToken('api')->plainTextToken)
            ->postJson('/api/posts', ['body' => 'Hello'])
            ->json('data.id');

        $before = UserNotification::query()->count();

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->postJson('/api/posts/'.$postId.'/like')
            ->assertOk();

        $this->assertSame($before, UserNotification::query()->count());
    }

    public function test_the_list_is_the_newest_fifty(): void
    {
        $member = User::factory()->create();
        $actor = User::factory()->manager()->create();
        $post = Post::create([
            PostModelEnum::body() => 'Hello',
            PostModelEnum::createdByUserId() => $actor->id,
        ]);

        foreach (range(1, 51) as $index) {
            $notification = UserNotification::create([
                UserNotificationModelEnum::userId() => $member->id,
                UserNotificationModelEnum::actorUserId() => $actor->id,
                UserNotificationModelEnum::actorName() => 'Actor',
                UserNotificationModelEnum::postId() => $post->id,
                UserNotificationModelEnum::type() => NotificationType::POST->value,
                UserNotificationModelEnum::snippet() => 'Note '.$index,
            ]);
            $notification->setAttribute(UserNotificationModelEnum::createdAt(), now()->addSeconds($index));
            $notification->saveQuietly();
        }

        $response = $this->withBearer($member->createToken('api')->plainTextToken)
            ->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonCount(50, 'data')
            ->assertJsonPath('data.0.snippet', 'Note 51');

        $snippets = collect($response->json('data'))->pluck('snippet');
        $this->assertFalse($snippets->contains('Note 1'));
    }

    public function test_a_device_token_follows_the_signed_in_user_and_can_be_removed(): void
    {
        $first = User::factory()->create();
        $second = User::factory()->create();

        $this->withBearer($first->createToken('api')->plainTextToken)
            ->postJson('/api/device-tokens', [
                'token' => '  phone-token  ',
                'platform' => 'ios',
            ])
            ->assertCreated()
            ->assertJsonPath('data.token', 'phone-token')
            ->assertJsonPath('data.platform', 'ios');

        $this->assertDatabaseHas(DeviceTokenModelEnum::tableName(), [
            DeviceTokenModelEnum::token() => 'phone-token',
            DeviceTokenModelEnum::userId() => $first->id,
            DeviceTokenModelEnum::platform() => 'ios',
        ]);

        $this->withBearer($second->createToken('api')->plainTextToken)
            ->postJson('/api/device-tokens', [
                'token' => 'phone-token',
                'platform' => 'android',
            ])
            ->assertOk()
            ->assertJsonPath('data.platform', 'android');

        $this->assertSame(1, DeviceToken::query()->count());
        $this->assertDatabaseHas(DeviceTokenModelEnum::tableName(), [
            DeviceTokenModelEnum::token() => 'phone-token',
            DeviceTokenModelEnum::userId() => $second->id,
        ]);

        $this->withBearer($first->createToken('api')->plainTextToken)
            ->deleteJson('/api/device-tokens', ['token' => 'phone-token'])
            ->assertNoContent();

        $this->assertSame(1, DeviceToken::query()->count());

        $this->withBearer($second->createToken('api')->plainTextToken)
            ->deleteJson('/api/device-tokens', ['token' => 'phone-token'])
            ->assertNoContent();

        $this->assertSame(0, DeviceToken::query()->count());
    }

    public function test_deleting_a_user_removes_notifications_and_device_tokens(): void
    {
        $admin = User::factory()->admin()->create();
        $author = User::factory()->manager()->create();
        $member = User::factory()->create();

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->postJson('/api/posts', ['body' => 'Hello'])
            ->assertCreated();

        DeviceToken::create([
            DeviceTokenModelEnum::userId() => $member->id,
            DeviceTokenModelEnum::token() => 'member-phone',
            DeviceTokenModelEnum::platform() => 'ios',
        ]);

        $this->withBearer($admin->createToken('api')->plainTextToken)
            ->deleteJson('/api/users/'.$member->id)
            ->assertNoContent();

        $this->assertDatabaseMissing(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $member->id,
        ]);
        $this->assertSame(0, DeviceToken::query()->count());
        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $admin->id,
        ]);
    }

    public function test_a_long_body_is_shortened_in_the_snippet(): void
    {
        $author = User::factory()->manager()->create();
        $member = User::factory()->create();
        $body = str_repeat('a', 200);

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->postJson('/api/posts', ['body' => $body])
            ->assertCreated();

        $snippet = UserNotification::query()
            ->where(UserNotificationModelEnum::userId(), $member->id)
            ->value(UserNotificationModelEnum::snippet());

        $this->assertSame(140, mb_strlen((string) $snippet));
        $this->assertStringEndsWith('…', (string) $snippet);
    }

    public function test_creating_or_updating_a_set_notifies_everyone_except_the_editor(): void
    {
        $editor = User::factory()->manager()->create([
            UserModelEnum::firstName() => 'Ada',
            UserModelEnum::lastName() => 'Lovelace',
        ]);
        $member = User::factory()->create();
        $manager = User::factory()->manager()->create();
        $admin = User::factory()->admin()->create();
        $song = Song::create([
            SongModelEnum::title() => 'Amazing Grace',
            SongModelEnum::content() => '[G]Amazing grace',
            SongModelEnum::createdByUserId() => $editor->id,
        ]);

        $created = $this->withBearer($editor->createToken('api')->plainTextToken)
            ->postJson('/api/sets', [
                'name' => 'Sunday Worship',
                'scheduledFor' => '2026-12-06T06:30:00Z',
                'createdByUserId' => $editor->id,
                'setSongs' => [
                    ['songId' => $song->id, 'position' => 1],
                ],
            ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Sunday Worship');

        $setId = $created->json('data.id');

        $this->assertDatabaseCount(UserNotificationModelEnum::tableName(), 3);
        $this->assertDatabaseMissing(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $editor->id,
        ]);

        foreach ([$member, $manager, $admin] as $recipient) {
            $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
                UserNotificationModelEnum::userId() => $recipient->id,
                UserNotificationModelEnum::actorUserId() => $editor->id,
                UserNotificationModelEnum::actorName() => 'Ada Lovelace',
                UserNotificationModelEnum::setId() => $setId,
                UserNotificationModelEnum::type() => NotificationType::SET_CREATED->value,
                UserNotificationModelEnum::snippet() => 'Sunday Worship',
            ]);
        }

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonPath('data.0.type', NotificationType::SET_CREATED->value)
            ->assertJsonPath('data.0.setId', $setId)
            ->assertJsonPath('data.0.postId', null)
            ->assertJsonPath('data.0.snippet', 'Sunday Worship')
            ->assertJsonPath('data.0.actor.name', 'Ada Lovelace');

        $this->withBearer($editor->createToken('api')->plainTextToken)
            ->putJson('/api/sets/'.$setId, [
                'name' => 'Sunday Worship',
                'notes' => 'Bring folders.',
            ])
            ->assertOk();

        $this->assertDatabaseCount(UserNotificationModelEnum::tableName(), 6);
        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $member->id,
            UserNotificationModelEnum::setId() => $setId,
            UserNotificationModelEnum::type() => NotificationType::SET_UPDATED->value,
            UserNotificationModelEnum::snippet() => 'Sunday Worship',
        ]);
        $this->assertDatabaseMissing(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $editor->id,
            UserNotificationModelEnum::type() => NotificationType::SET_UPDATED->value,
        ]);

        $this->withBearer($editor->createToken('api')->plainTextToken)
            ->deleteJson('/api/sets/'.$setId)
            ->assertNoContent();

        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $member->id,
            UserNotificationModelEnum::type() => NotificationType::SET_CREATED->value,
            UserNotificationModelEnum::setId() => null,
        ]);
        $this->assertDatabaseMissing(SetModelEnum::tableName(), [
            'id' => $setId,
        ]);
    }
}
