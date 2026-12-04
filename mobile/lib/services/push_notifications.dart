import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../config/firebase_options.dart';
import 'app_link.dart';
import 'notification_api.dart';

@pragma('vm:entry-point')
Future<void> choirdFirebaseBackgroundHandler(RemoteMessage message) async {
  final options = choirdFirebaseOptions;
  if (options == null) {
    return;
  }

  await Firebase.initializeApp(options: options);
}

class PushNotifications {
  PushNotifications({
    required NotificationApi api,
    required this.onOpen,
    required this.onReceived,
  }) : _api = api;

  final NotificationApi _api;
  final void Function(AppDestination link) onOpen;
  final Future<void> Function() onReceived;

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool _started = false;
  int _generation = 0;
  String? _token;

  static Future<void> prepare() async {
    final options = choirdFirebaseOptions;
    if (options == null) {
      return;
    }

    await Firebase.initializeApp(options: options);
    FirebaseMessaging.onBackgroundMessage(choirdFirebaseBackgroundHandler);
  }

  Future<void> start() async {
    if (_started || choirdFirebaseOptions == null) {
      return;
    }

    _started = true;
    final generation = ++_generation;

    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: _onLocalResponse,
      );
      final android = _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(_postsChannel);
      await android?.createNotificationChannel(_setsChannel);
      await _local
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);

      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: false,
            badge: true,
            sound: false,
          );

      FirebaseMessaging.onMessage.listen((message) async {
        if (generation != _generation) {
          return;
        }
        await _showForeground(message);
        await onReceived();
      });
      FirebaseMessaging.onMessageOpenedApp.listen(_openFromMessage);
      // onRegistered reports an installation id. Delivery uses the token.
      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        if (generation != _generation) {
          return;
        }
        _register(token);
      });

      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (generation != _generation) {
        return;
      }
      if (initial != null) {
        _openFromMessage(initial);
      }

      final launch = await _local.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if (generation == _generation &&
          launch?.didNotificationLaunchApp == true &&
          response != null) {
        _onLocalResponse(response);
      }

      // ignore: deprecated_member_use
      await _register(await FirebaseMessaging.instance.getToken());
    } catch (_) {
      _started = false;
    }
  }

  Future<void> stop() async {
    _generation++;
    _started = false;
    final token = _token;
    _token = null;
    if (token == null) {
      return;
    }

    try {
      await _api.deleteDeviceToken(token);
    } catch (_) {
      // Signing out still finishes. The next sign-in replaces this token.
    }
  }

  Future<void> _register(String? token) async {
    if (token == null || token.isEmpty || _generation == 0) {
      return;
    }

    final platform = Platform.isIOS
        ? 'ios'
        : Platform.isAndroid
        ? 'android'
        : null;
    if (platform == null) {
      return;
    }

    _token = token;
    try {
      await _api.registerDeviceToken(token: token, platform: platform);
    } catch (_) {
      // The in-app list works even when the phone cannot register for push.
    }
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    final destination = _destinationFromData(message.data);
    if (notification == null || destination == null) {
      return;
    }

    final channel = destination is PendingSetLink
        ? _setsChannel
        : _postsChannel;
    await _local.show(
      id: destination.notificationId ?? _targetId(destination),
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentList: true,
          presentSound: true,
        ),
      ),
      payload: _payload(destination),
    );
  }

  void _openFromMessage(RemoteMessage message) {
    final destination = _destinationFromData(message.data);
    if (destination == null) {
      return;
    }

    onOpen(destination);
  }

  void _onLocalResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) {
      return;
    }

    final destination = _destinationFromPayload(payload);
    if (destination == null) {
      return;
    }

    onOpen(destination);
  }

  AppDestination? _destinationFromData(Map<String, dynamic> data) {
    final notificationId = int.tryParse('${data['notificationId'] ?? ''}');
    final setId = int.tryParse('${data['setId'] ?? ''}');
    if (setId != null) {
      return PendingSetLink(setId: setId, notificationId: notificationId);
    }

    final postId = int.tryParse('${data['postId'] ?? ''}');
    if (postId == null) {
      return null;
    }

    return PendingPostLink(postId: postId, notificationId: notificationId);
  }

  AppDestination? _destinationFromPayload(String payload) {
    if (payload.startsWith('set:')) {
      return _linkFromParts(payload.substring(4), isSet: true);
    }

    final raw = payload.startsWith('post:') ? payload.substring(5) : payload;
    return _linkFromParts(raw, isSet: false);
  }

  AppDestination? _linkFromParts(String raw, {required bool isSet}) {
    final parts = raw.split('|');
    final id = int.tryParse(parts.first);
    if (id == null) {
      return null;
    }

    final notificationId = parts.length > 1 ? int.tryParse(parts[1]) : null;
    if (isSet) {
      return PendingSetLink(setId: id, notificationId: notificationId);
    }

    return PendingPostLink(postId: id, notificationId: notificationId);
  }

  int _targetId(AppDestination destination) {
    return switch (destination) {
      PendingPostLink(:final postId) => postId,
      PendingSetLink(:final setId) => setId,
    };
  }

  String _payload(AppDestination destination) {
    return switch (destination) {
      PendingPostLink(:final postId, :final notificationId) =>
        'post:$postId|${notificationId ?? ''}',
      PendingSetLink(:final setId, :final notificationId) =>
        'set:$setId|${notificationId ?? ''}',
    };
  }
}

const AndroidNotificationChannel _postsChannel = AndroidNotificationChannel(
  'posts',
  'Posts',
  description: 'New posts and comments',
  importance: Importance.high,
);

const AndroidNotificationChannel _setsChannel = AndroidNotificationChannel(
  'sets',
  'Sets',
  description: 'New and updated set lists',
  importance: Importance.high,
);
