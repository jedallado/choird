<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\DeviceToken\DeviceTokenDeleteRequest;
use App\Http\Requests\DeviceToken\DeviceTokenPostRequest;
use App\Http\Resources\DeviceTokenResource;
use App\Models\User;
use App\Services\DeviceToken\DeleteDeviceToken;
use App\Services\DeviceToken\UpsertDeviceToken;
use Illuminate\Http\Response;

class DeviceTokenController extends Controller
{
    public function store(DeviceTokenPostRequest $request, UpsertDeviceToken $upsertDeviceToken): DeviceTokenResource
    {
        $user = $request->user();

        if (! $user instanceof User) {
            abort(401);
        }

        return new DeviceTokenResource($upsertDeviceToken->handle($user, $request->validated()));
    }

    public function destroy(DeviceTokenDeleteRequest $request, DeleteDeviceToken $deleteDeviceToken): Response
    {
        $user = $request->user();

        if (! $user instanceof User) {
            abort(401);
        }

        $deleteDeviceToken->handle($user, $request->validated());

        return response()->noContent();
    }
}
