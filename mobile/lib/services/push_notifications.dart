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
  final void Function(PendingPostLink link) onOpen;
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
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);

      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );

      FirebaseMessaging.onMessage.listen((message) async {
        if (generation != _generation) {
          return;
        }
        if (Platform.isAndroid) {
          await _showForeground(message);
        }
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
    final postId = int.tryParse(message.data['postId'] ?? '');
    final notificationId = int.tryParse(message.data['notificationId'] ?? '');
    if (notification == null || postId == null) {
      return;
    }

    await _local.show(
      id: notificationId ?? postId,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: _payload(postId, notificationId),
    );
  }

  void _openFromMessage(RemoteMessage message) {
    final postId = int.tryParse(message.data['postId'] ?? '');
    if (postId == null) {
      return;
    }

    onOpen(
      PendingPostLink(
        postId: postId,
        notificationId: int.tryParse(message.data['notificationId'] ?? ''),
      ),
    );
  }

  void _onLocalResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) {
      return;
    }

    final parts = payload.split('|');
    final postId = int.tryParse(parts.first);
    if (postId == null) {
      return;
    }

    onOpen(
      PendingPostLink(
        postId: postId,
        notificationId: parts.length > 1 ? int.tryParse(parts[1]) : null,
      ),
    );
  }

  String _payload(int postId, int? notificationId) {
    return '$postId|${notificationId ?? ''}';
  }
}

const AndroidNotificationChannel _channel = AndroidNotificationChannel(
  'posts',
  'Posts',
  description: 'New posts and comments',
  importance: Importance.high,
);
