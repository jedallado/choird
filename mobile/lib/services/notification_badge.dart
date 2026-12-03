import 'package:flutter/material.dart';

import 'app_icon_badge.dart';
import 'notification_api.dart';

class NotificationBadge extends ChangeNotifier {
  NotificationBadge({required NotificationApi api}) : _api = api;

  final NotificationApi _api;

  int count = 0;

  Future<void> refresh() async {
    try {
      final next = await _api.fetchUnreadCount();
      if (next != count) {
        count = next;
        notifyListeners();
      }
      await AppIconBadge.setCount(next);
    } catch (_) {
      // The menu keeps the last count when the phone cannot reach the server.
    }
  }
}

class NotificationScope extends InheritedNotifier<NotificationBadge> {
  const NotificationScope({
    super.key,
    required NotificationBadge badge,
    required super.child,
  }) : super(notifier: badge);

  static NotificationBadge? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<NotificationScope>()
        ?.notifier;
  }

  static int countOf(BuildContext context) {
    return maybeOf(context)?.count ?? 0;
  }

  static NotificationBadge? read(BuildContext context) {
    return context.findAncestorWidgetOfExactType<NotificationScope>()?.notifier;
  }
}
