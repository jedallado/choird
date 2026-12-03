import 'package:flutter/material.dart';

class PendingPostLink {
  const PendingPostLink({required this.postId, this.notificationId});

  final int postId;
  final int? notificationId;
}

class AppLink extends ChangeNotifier {
  PendingPostLink? pending;

  void open(PendingPostLink link) {
    pending = link;
    notifyListeners();
  }

  PendingPostLink? take() {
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
