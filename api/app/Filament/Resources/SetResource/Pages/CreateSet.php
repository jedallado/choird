<?php

namespace App\Filament\Resources\SetResource\Pages;

use App\Enums\Models\SetModelEnum;
use App\Enums\NotificationType;
use App\Filament\Resources\SetResource;
use App\Models\Set;
use App\Models\User;
use App\Services\UserNotification\CreateSetUserNotifications;
use Filament\Resources\Pages\CreateRecord;

class CreateSet extends CreateRecord
{
    protected static string $resource = SetResource::class;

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
