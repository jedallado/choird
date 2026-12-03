<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\CurrentUserController;
use App\Http\Controllers\Api\DeviceTokenController;
use App\Http\Controllers\Api\PostCommentController;
use App\Http\Controllers\Api\PostController;
use App\Http\Controllers\Api\PostLikeController;
use App\Http\Controllers\Api\SetController;
use App\Http\Controllers\Api\SongController;
use App\Http\Controllers\Api\UserController;
use App\Http\Controllers\Api\UserNotificationController;
use Illuminate\Support\Facades\Route;

Route::post('login', [AuthController::class, 'login'])->middleware('throttle:10,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::post('logout', [AuthController::class, 'logout']);
    Route::get('user', [CurrentUserController::class, 'show']);
    Route::put('user', [CurrentUserController::class, 'update']);
    Route::apiResource('users', UserController::class);
    Route::apiResource('categories', CategoryController::class)->only(['index', 'show']);
    Route::apiResource('songs', SongController::class);
    Route::apiResource('sets', SetController::class);
    Route::apiResource('posts', PostController::class);
    Route::post('posts/{post}/comments', [PostCommentController::class, 'store']);
    Route::delete('posts/{post}/comments/{postComment}', [PostCommentController::class, 'destroy']);
    Route::post('posts/{post}/like', [PostLikeController::class, 'store']);
    Route::delete('posts/{post}/like', [PostLikeController::class, 'destroy']);
    Route::get('notifications/unread-count', [UserNotificationController::class, 'unreadCount']);
    Route::get('notifications', [UserNotificationController::class, 'index']);
    Route::post('notifications/{userNotification}/read', [UserNotificationController::class, 'markRead']);
    Route::post('device-tokens', [DeviceTokenController::class, 'store']);
    Route::delete('device-tokens', [DeviceTokenController::class, 'destroy']);
});
