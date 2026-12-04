<?php

namespace App\Filament\Resources\SetResource\Pages;

use App\Enums\Models\SetModelEnum;
use App\Enums\Models\SetSongModelEnum;
use App\Enums\NotificationType;
use App\Filament\Resources\SetResource;
use App\Models\Set;
use App\Models\User;
use App\Services\UserNotification\CreateSetUserNotifications;
use Filament\Resources\Pages\CreateRecord;
use Illuminate\Support\Str;

class CreateSet extends CreateRecord
{
    public const DUPLICATE_QUERY_PARAMETER = 'duplicate';

    protected static string $resource = SetResource::class;

    protected function fillForm(): void
    {
        $this->callHook('beforeFill');

        $data = $this->duplicateSourceData();

        if ($data === null) {
            $this->form->fill();
        } else {
            $this->form->fill($data);
        }

        $this->callHook('afterFill');
    }

    /**
     * @return array<string, mixed>|null
     */
    private function duplicateSourceData(): ?array
    {
        $setId = request()->integer(self::DUPLICATE_QUERY_PARAMETER);

        if ($setId < 1) {
            return null;
        }

        $set = Set::query()->with('setSongs')->find($setId);

        if (! $set instanceof Set) {
            return null;
        }

        $songs = [];

        foreach ($set->setSongs as $setSong) {
            $songs[(string) Str::uuid()] = [
                SetSongModelEnum::songId() => $setSong->getAttribute(SetSongModelEnum::songId()),
            ];
        }

        return [
            SetModelEnum::name() => $set->getAttribute(SetModelEnum::name()),
            SetModelEnum::scheduledFor() => $set->getAttribute(SetModelEnum::scheduledFor()),
            SetModelEnum::notes() => $set->getAttribute(SetModelEnum::notes()),
            SetModelEnum::CLIENT_SET_SONGS->value => $songs,
        ];
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array<string, mixed>
     */
    protected function mutateFormDataBeforeCreate(array $data): array
    {
        $data[SetModelEnum::createdByUserId()] = auth()->id();

        return $data;
    }

    protected function afterCreate(): void
    {
        $actor = auth()->user();
        $set = $this->getRecord();

        if ($actor instanceof User && $set instanceof Set) {
            app(CreateSetUserNotifications::class)->handle($set, $actor, NotificationType::SET_CREATED);
        }
    }
}
