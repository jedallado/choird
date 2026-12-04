<?php

namespace App\Filament\Resources\SetResource\Pages;

use App\Enums\NotificationType;
use App\Filament\Resources\SetResource;
use App\Models\Set;
use App\Models\User;
use App\Services\UserNotification\CreateSetUserNotifications;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;

class EditSet extends EditRecord
{
    protected static string $resource = SetResource::class;

    protected function getHeaderActions(): array
    {
        return [
            SetResource::getDuplicateAction(),
            DeleteAction::make(),
        ];
    }

    protected function afterSave(): void
    {
        $actor = auth()->user();
        $set = $this->getRecord();

        if ($actor instanceof User && $set instanceof Set) {
            app(CreateSetUserNotifications::class)->handle($set, $actor, NotificationType::SET_UPDATED);
        }
    }
}
