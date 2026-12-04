import 'package:flutter/material.dart';

sealed class AppDestination {
  const AppDestination({this.notificationId});

  final int? notificationId;
}

class PendingPostLink extends AppDestination {
  const PendingPostLink({required this.postId, super.notificationId});

  final int postId;
}

class PendingSetLink extends AppDestination {
  const PendingSetLink({required this.setId, super.notificationId});

  final int setId;
}

class AppLink extends ChangeNotifier {
  AppDestination? pending;

  void open(AppDestination link) {
    pending = link;
    notifyListeners();
  }

  AppDestination? take() {
    final current = pending;
    pending = null;
    return current;
  }
}

class AppLinkScope extends InheritedNotifier<AppLink> {
  const AppLinkScope({super.key, required AppLink link, required super.child})
    : super(notifier: link);

  static AppLink? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppLinkScope>()?.notifier;
  }

  static AppLink? read(BuildContext context) {
    return context.findAncestorWidgetOfExactType<AppLinkScope>()?.notifier;
  }
}
