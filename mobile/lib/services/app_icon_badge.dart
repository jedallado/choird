import 'package:app_badge_plus/app_badge_plus.dart';

abstract final class AppIconBadge {
  static Future<void> setCount(int count) async {
    try {
      await AppBadgePlus.updateBadge(count);
    } catch (_) {
      // The icon badge is unavailable in tests and on some Android launchers.
    }
  }
}
