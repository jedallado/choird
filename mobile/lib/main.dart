import 'dart:io';

import 'package:flutter/material.dart';

import 'screens/login_screen.dart';
import 'screens/main_screen.dart';
import 'services/app_link.dart';
import 'services/auth_controller.dart';
import 'services/notification_api.dart';
import 'services/notification_badge.dart';
import 'services/post_api.dart';
import 'services/push_notifications.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotifications.prepare();
  runApp(const ChoirdApp());
}

class ChoirdApp extends StatefulWidget {
  const ChoirdApp({
    super.key,
    this.authController,
    this.postApi,
    this.notificationApi,
  });

  final AuthController? authController;
  final PostApi? postApi;
  final NotificationApi? notificationApi;

  @override
  State<ChoirdApp> createState() => _ChoirdAppState();
}

class _ChoirdAppState extends State<ChoirdApp> with WidgetsBindingObserver {
  late final AuthController _auth;
  late final NotificationApi _notificationApi;
  late final NotificationBadge _badge;
  late final AppLink _appLink;
  late final PushNotifications _push;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _auth = widget.authController ?? AuthController();
    AuthController.instance = _auth;
    _notificationApi =
        widget.notificationApi ??
        (Platform.environment.containsKey('FLUTTER_TEST')
            ? QuietNotificationApi()
            : NotificationApi());
    _badge = NotificationBadge(api: _notificationApi);
    _appLink = AppLink();
    _push = PushNotifications(
      api: _notificationApi,
      onOpen: _appLink.open,
      onReceived: _badge.refresh,
    );
    _auth.beforeSignOut = _push.stop;
    _auth.addListener(_onSession);
    _auth.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _auth.removeListener(_onSession);
    if (AuthController.instance == _auth) {
      AuthController.instance = null;
    }
    if (_auth.beforeSignOut == _push.stop) {
      _auth.beforeSignOut = null;
    }
    _auth.dispose();
    _badge.dispose();
    _appLink.dispose();
    super.dispose();
  }

  void _onSession() {
    if (_auth.session == null) {
      return;
    }

    _badge.refresh();
    _push.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _auth.expireIfNeeded();
      if (_auth.session != null) {
        _badge.refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: _auth,
      child: NotificationScope(
        badge: _badge,
        child: AppLinkScope(
          link: _appLink,
          child: MaterialApp(
            title: 'Choird',
            theme: AppTheme.light,
            home: ListenableBuilder(
              listenable: _auth,
              builder: (context, _) {
                if (!_auth.isReady) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                if (_auth.session == null) {
                  return const LoginScreen();
                }

                return MainScreen(
                  postApi: widget.postApi,
                  notificationApi: _notificationApi,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
