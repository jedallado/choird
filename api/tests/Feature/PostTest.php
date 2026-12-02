<?php

namespace Tests\Feature;

use App\Enums\Models\PostCommentModelEnum;
use App\Enums\Models\PostLikeModelEnum;
use App\Enums\Models\PostModelEnum;
use App\Enums\Models\UserModelEnum;
use App\Enums\UserRole;
use App\Models\Post;
use App\Models\PostLike;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PostTest extends TestCase
{
    use RefreshDatabase;

    public function test_guests_cannot_read_posts(): void
    {
        $this->getJson('/api/posts')->assertUnauthorized();
    }

    public function test_members_can_read_the_newest_posts_and_the_author_name(): void
    {
        $author = User::factory()->manager()->create([
            UserModelEnum::firstName() => 'Ada',
            UserModelEnum::lastName() => 'Lovelace',
        ]);
        $member = User::factory()->create();

        foreach (range(1, 21) as $index) {
            $this->makePost($author, 'Post '.$index, now()->subMinutes(22 - $index));
        }

        $response = $this->withBearer($member->createToken('api')->plainTextToken)
            ->getJson('/api/posts')
            ->assertOk()
            ->assertJsonCount(20, 'data')
            ->assertJsonPath('data.0.body', 'Post 21')
            ->assertJsonPath('data.0.author.name', 'Ada Lovelace')
            ->assertJsonPath('data.0.author.id', $author->id)
            ->assertJsonPath('data.0.likeCount', 0)
            ->assertJsonPath('data.0.likedByMe', false)
            ->assertJsonPath('data.0.commentCount', 0)
            ->assertJsonPath('data.19.body', 'Post 2')
            ->assertJsonMissingPath('data.0.author.email')
            ->assertJsonMissingPath('data.0.comments');

        $bodies = collect($response->json('data'))->pluck('body');
        $this->assertFalse($bodies->contains('Post 1'));
    }

    public function test_members_cannot_create_update_or_delete_posts(): void
    {
        $member = User::factory()->create();
        $post = $this->makePost(User::factory()->manager()->create(), 'Hello');
        $token = $member->createToken('api')->plainTextToken;

        $this->withBearer($token)->postJson('/api/posts', [
            'body' => 'A member post',
        ])->assertForbidden();

        $this->withBearer($token)->putJson('/api/posts/'.$post->id, [
            'body' => 'Changed',
        ])->assertForbidden();

        $this->withBearer($token)->deleteJson('/api/posts/'.$post->id)->assertForbidden();

        $this->assertDatabaseHas(PostModelEnum::tableName(), [
            'id' => $post->id,
            PostModelEnum::body() => 'Hello',
        ]);
    }

    public function test_a_leader_can_create_a_text_post(): void
    {
        $manager = User::factory()->manager()->create([
            UserModelEnum::firstName() => 'Grace',
            UserModelEnum::lastName() => 'Hopper',
        ]);

        $this->withBearer($manager->createToken('api')->plainTextToken)
            ->postJson('/api/posts', [
                'body' => '  Rehearsal moved to 7.  ',
            ])
            ->assertCreated()
            ->assertJsonPath('data.body', 'Rehearsal moved to 7.')
            ->assertJsonPath('data.author.name', 'Grace Hopper')
            ->assertJsonPath('data.likeCount', 0)
            ->assertJsonPath('data.commentCount', 0)
            ->assertJsonPath('data.comments', [])
            ->assertJsonMissingPath('data.author.email');

        $this->assertDatabaseHas(PostModelEnum::tableName(), [
            PostModelEnum::body() => 'Rehearsal moved to 7.',
            PostModelEnum::createdByUserId() => $manager->id,
        ]);
    }

    public function test_a_post_body_must_be_text_within_the_limit(): void
    {
        $manager = User::factory()->manager()->create();
        $token = $manager->createToken('api')->plainTextToken;

        $this->withBearer($token)->postJson('/api/posts', [
            'body' => '   ',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors([PostModelEnum::body()])
            ->assertJsonPath('errors.body.0', 'Body is required.');

        $this->withBearer($token)->postJson('/api/posts', [
            'body' => str_repeat('a', PostModelEnum::BODY_MAX_LENGTH + 1),
        ])->assertUnprocessable()
            ->assertJsonPath('errors.body.0', 'Body may not be greater than '.PostModelEnum::BODY_MAX_LENGTH.' characters.');

        $this->withBearer($token)->postJson('/api/posts', [
            'body' => str_repeat('a', PostModelEnum::BODY_MAX_LENGTH),
        ])->assertCreated();
    }

    public function test_only_the_author_who_can_still_lead_can_change_a_post(): void
    {
        $author = User::factory()->manager()->create();
        $otherManager = User::factory()->manager()->create();
        $admin = User::factory()->admin()->create();
        $post = $this->makePost($author, 'Original');

        $this->withBearer($otherManager->createToken('api')->plainTextToken)
            ->putJson('/api/posts/'.$post->id, ['body' => 'Nope'])
            ->assertForbidden();

        $this->withBearer($admin->createToken('api')->plainTextToken)
            ->deleteJson('/api/posts/'.$post->id)
            ->assertForbidden();

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->putJson('/api/posts/'.$post->id, ['body' => '  Updated  '])
            ->assertOk()
            ->assertJsonPath('data.body', 'Updated');

        $post->refresh();
        $createdAt = $post->getAttribute(PostModelEnum::createdAt());
        $updatedAt = $post->getAttribute(PostModelEnum::updatedAt());
        $this->assertTrue($updatedAt->greaterThan($createdAt));

        $updatedAtBeforeSameBody = $post->getAttribute(PostModelEnum::updatedAt());
        $this->travel(5)->minutes();

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->putJson('/api/posts/'.$post->id, ['body' => 'Updated'])
            ->assertOk()
            ->assertJsonPath('data.body', 'Updated');

        $post->refresh();
        $this->assertTrue(
            $post->getAttribute(PostModelEnum::updatedAt())->equalTo($updatedAtBeforeSameBody)
        );

        $author->update([
            UserModelEnum::role() => UserRole::MEMBER,
        ]);

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->putJson('/api/posts/'.$post->id, ['body' => 'After demotion'])
            ->assertForbidden();

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->deleteJson('/api/posts/'.$post->id)
            ->assertForbidden();
    }

    public function test_deleting_a_post_removes_its_comments_and_likes(): void
    {
        $author = User::factory()->manager()->create();
        $member = User::factory()->create();
        $post = $this->makePost($author, 'Going away');
        $comment = $post->comments()->create([
            PostCommentModelEnum::body() => 'See you',
            PostCommentModelEnum::createdByUserId() => $member->id,
        ]);
        $like = PostLike::create([
            PostLikeModelEnum::postId() => $post->id,
            PostLikeModelEnum::userId() => $member->id,
        ]);

        $this->withBearer($author->createToken('api')->plainTextToken)
            ->deleteJson('/api/posts/'.$post->id)
            ->assertNoContent();

        $this->assertModelMissing($post);
        $this->assertModelMissing($comment);
        $this->assertModelMissing($like);
    }

    public function test_anyone_can_comment_and_comments_are_newest_first(): void
    {
        $author = User::factory()->manager()->create();
        $member = User::factory()->create([
            UserModelEnum::firstName() => 'Lin',
            UserModelEnum::lastName() => 'Manuel',
        ]);
        $post = $this->makePost($author, 'Set list is up');

        $this->travelTo(now()->subMinute());
        $post->comments()->create([
            PostCommentModelEnum::body() => 'Older note',
            PostCommentModelEnum::createdByUserId() => $author->id,
        ]);
        $this->travelBack();

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->postJson('/api/posts/'.$post->id.'/comments', [
                'body' => '  Newest note  ',
            ])
            ->assertCreated()
            ->assertJsonPath('data.body', 'Newest note')
            ->assertJsonPath('data.author.name', 'Lin Manuel')
            ->assertJsonMissingPath('data.author.email');

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->getJson('/api/posts/'.$post->id)
            ->assertOk()
            ->assertJsonPath('data.commentCount', 2)
            ->assertJsonPath('data.comments.0.body', 'Newest note')
            ->assertJsonPath('data.comments.0.author.name', 'Lin Manuel')
            ->assertJsonPath('data.comments.1.body', 'Older note')
            ->assertJsonMissingPath('data.comments.0.author.email');

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->postJson('/api/posts/'.$post->id.'/comments', [
                'body' => '   ',
            ])
            ->assertUnprocessable()
            ->assertJsonPath('errors.body.0', 'Comment is required.');

        $this->withBearer($member->createToken('api')->plainTextToken)
            ->postJson('/api/posts/'.$post->id.'/comments', [
                'body' => str_repeat('b', PostCommentModelEnum::BODY_MAX_LENGTH + 1),
            ])
            ->assertUnprocessable()
            ->assertJsonPath(
                'errors.body.0',
                'Comment may not be greater than '.PostCommentModelEnum::BODY_MAX_LENGTH.' characters.'
            );
    }

    public function test_comment_deletion_follows_the_author_and_admin_rules(): void
    {
        $author = User::factory()->manager()->create();
        $commenter = User::factory()->create();
        $otherManager = User::factory()->manager()->create();
        $admin = User::factory()->admin()->create();
        $otherPost = $this->makePost($author, 'Other');
        $post = $this->makePost($author, 'Hello');
        $comment = $post->comments()->create([
            PostCommentModelEnum::body() => 'A comment',
            PostCommentModelEnum::createdByUserId() => $commenter->id,
        ]);

        $this->withBearer($otherManager->createToken('api')->plainTextToken)
            ->deleteJson('/api/posts/'.$post->id.'/comments/'.$comment->id)
            ->assertForbidden();

        $this->withBearer($commenter->createToken('api')->plainTextToken)
            ->deleteJson('/api/posts/'.$otherPost->id.'/comments/'.$comment->id)
            ->assertNotFound();

        $this->assertModelExists($comment);

        $this->withBearer($admin->createToken('api')->plainTextToken)
            ->deleteJson('/api/posts/'.$post->id.'/comments/'.$comment->id)
            ->assertNoContent();

        $this->assertModelMissing($comment);

        $ownComment = $post->comments()->create([
            PostCommentModelEnum::body() => 'Mine',
            PostCommentModelEnum::createdByUserId() => $commenter->id,
        ]);

        $this->withBearer($commenter->createToken('api')->plainTextToken)
            ->deleteJson('/api/posts/'.$post->id.'/comments/'.$ownComment->id)
            ->assertNoContent();

        $this->assertModelMissing($ownComment);
    }

    public function test_likes_are_one_per_person_and_can_be_removed(): void
    {
        $author = User::factory()->manager()->create();
        $member = User::factory()->create();
        $post = $this->makePost($author, 'Like me');
        $token = $member->createToken('api')->plainTextToken;

        $this->withBearer($token)
            ->postJson('/api/posts/'.$post->id.'/like')
            ->assertOk()
            ->assertJsonPath('data.likeCount', 1)
            ->assertJsonPath('data.likedByMe', true);

        $this->withBearer($token)
            ->postJson('/api/posts/'.$post->id.'/like')
            ->assertOk()
            ->assertJsonPath('data.likeCount', 1)
            ->assertJsonPath('data.likedByMe', true);

        $this->assertSame(1, PostLike::query()->count());

        $this->withBearer($token)
            ->getJson('/api/posts')
            ->assertOk()
            ->assertJsonPath('data.0.likeCount', 1)
            ->assertJsonPath('data.0.likedByMe', true);

        $this->withBearer($token)
            ->deleteJson('/api/posts/'.$post->id.'/like')
            ->assertOk()
            ->assertJsonPath('data.likeCount', 0)
            ->assertJsonPath('data.likedByMe', false);

        $this->withBearer($token)
            ->deleteJson('/api/posts/'.$post->id.'/like')
            ->assertOk()
            ->assertJsonPath('data.likeCount', 0)
            ->assertJsonPath('data.likedByMe', false);

        $this->assertSame(0, PostLike::query()->count());
    }

    private function makePost(User $author, string $body, mixed $at = null): Post
    {
        $post = Post::create([
            PostModelEnum::body() => $body,
            PostModelEnum::createdByUserId() => $author->id,
        ]);

        if ($at !== null) {
            $post->forceFill([
                PostModelEnum::createdAt() => $at,
                PostModelEnum::updatedAt() => $at,
            ])->save();
        }

        return $post->refresh();
    }
}
