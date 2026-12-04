<?php

namespace Tests\Feature;

use App\Enums\Models\SetModelEnum;
use App\Enums\Models\SetSongModelEnum;
use App\Enums\Models\SongModelEnum;
use App\Enums\Models\UserNotificationModelEnum;
use App\Enums\NotificationType;
use App\Filament\Resources\SetResource;
use App\Filament\Resources\SetResource\Pages\CreateSet;
use App\Filament\Resources\SetResource\Pages\EditSet;
use App\Filament\Resources\SetResource\Pages\ListSets;
use App\Models\Set;
use App\Models\Song;
use App\Models\User;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Livewire\Livewire;
use Tests\TestCase;

class DuplicateSetTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));
    }

    public function test_duplicate_opens_the_create_form_without_saving_a_set(): void
    {
        $originalAuthor = User::factory()->manager()->create();
        $admin = User::factory()->admin()->create();
        $member = User::factory()->create();
        $firstSong = $this->song('Amazing Grace');
        $secondSong = $this->song('How Great Thou Art');
        $scheduledFor = Carbon::parse('2026-08-02 14:00:00');

        $set = Set::create([
            SetModelEnum::name() => 'Sunday Worship',
            SetModelEnum::scheduledFor() => $scheduledFor,
            SetModelEnum::notes() => 'Bring folders.',
            SetModelEnum::createdByUserId() => $originalAuthor->id,
        ]);
        $set->setSongs()->createMany([
            [
                SetSongModelEnum::songId() => $firstSong->id,
                SetSongModelEnum::position() => 1,
            ],
            [
                SetSongModelEnum::songId() => $secondSong->id,
                SetSongModelEnum::position() => 2,
            ],
        ]);

        $duplicateUrl = SetResource::getUrl('create', [
            CreateSet::DUPLICATE_QUERY_PARAMETER => $set->getKey(),
        ]);

        Livewire::actingAs($admin)
            ->test(ListSets::class)
            ->assertTableActionHasUrl('duplicate', $duplicateUrl, $set);

        Livewire::actingAs($admin)
            ->test(EditSet::class, ['record' => $set->getKey()])
            ->assertActionHasUrl('duplicate', $duplicateUrl);

        $this->assertSame(1, Set::query()->count());

        $component = Livewire::withQueryParams([
            CreateSet::DUPLICATE_QUERY_PARAMETER => $set->getKey(),
        ])
            ->actingAs($admin)
            ->test(CreateSet::class);

        $this->assertSame(1, Set::query()->count());

        /** @var array<string, mixed> $state */
        $state = $component->get('data');

        $this->assertSame('Sunday Worship', $state[SetModelEnum::name()]);
        $this->assertSame('Bring folders.', $state[SetModelEnum::notes()]);
        $this->assertSame(
            $scheduledFor->format('Y-m-d H:i:s'),
            Carbon::parse($state[SetModelEnum::scheduledFor()])->format('Y-m-d H:i:s'),
        );

        $songIds = collect($state[SetModelEnum::CLIENT_SET_SONGS->value])
            ->pluck(SetSongModelEnum::songId())
            ->map(fn (mixed $id): int => (int) $id)
            ->all();

        $this->assertSame([$firstSong->id, $secondSong->id], $songIds);

        $component
            ->call('create')
            ->assertHasFormErrors([SetModelEnum::scheduledFor()]);

        $this->assertSame(1, Set::query()->count());
        $this->assertDatabaseCount(UserNotificationModelEnum::tableName(), 0);

        $component
            ->fillForm([
                SetModelEnum::scheduledFor() => '2026-08-09 14:00:00',
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $this->assertSame(2, Set::query()->count());

        $copy = Set::query()->whereKeyNot($set->id)->firstOrFail();

        $this->assertSame('Sunday Worship', $copy->getAttribute(SetModelEnum::name()));
        $this->assertSame('Bring folders.', $copy->getAttribute(SetModelEnum::notes()));
        $this->assertSame($admin->id, $copy->getAttribute(SetModelEnum::createdByUserId()));
        $this->assertSame(
            [$firstSong->id, $secondSong->id],
            $copy->setSongs()->orderBy(SetSongModelEnum::position())->pluck(SetSongModelEnum::songId())->all(),
        );
        $this->assertSame(
            [1, 2],
            $copy->setSongs()->orderBy(SetSongModelEnum::position())->pluck(SetSongModelEnum::position())->all(),
        );

        $set->refresh();
        $this->assertSame($originalAuthor->id, $set->getAttribute(SetModelEnum::createdByUserId()));
        $this->assertSame(
            [$firstSong->id, $secondSong->id],
            $set->setSongs()->orderBy(SetSongModelEnum::position())->pluck(SetSongModelEnum::songId())->all(),
        );

        $this->assertDatabaseHas(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::userId() => $member->id,
            UserNotificationModelEnum::setId() => $copy->id,
            UserNotificationModelEnum::type() => NotificationType::SET_CREATED->value,
        ]);
        $this->assertDatabaseMissing(UserNotificationModelEnum::tableName(), [
            UserNotificationModelEnum::type() => NotificationType::SET_UPDATED->value,
        ]);
    }

    private function song(string $title): Song
    {
        return Song::create([
            SongModelEnum::title() => $title,
            SongModelEnum::content() => '[G]'.$title,
        ]);
    }
}
