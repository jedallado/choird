import 'package:flutter/material.dart';

import '../services/notification_badge.dart';
import '../theme/app_colors.dart';

class OpenMenuButton extends StatelessWidget {
  const OpenMenuButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  static Widget? leading(VoidCallback? onOpenMenu) {
    if (onOpenMenu == null) {
      return null;
    }

    return OpenMenuButton(onPressed: onOpenMenu);
  }

  @override
  Widget build(BuildContext context) {
    final count = NotificationScope.countOf(context);
    final label = count > 99 ? '99+' : '$count';

    return IconButton(
      tooltip: 'Open menu',
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.highlight,
        label: Text(label),
        child: const Icon(Icons.menu),
      ),
    );
  }
}
