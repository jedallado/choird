import 'package:flutter/material.dart';

import '../../models/app_notification.dart';
import '../../services/app_link.dart';
import '../../services/notification_api.dart';
import '../../services/notification_badge.dart';
import '../../theme/app_colors.dart';
import '../../utils/relative_time.dart';
import '../../widgets/open_menu_button.dart';
import '../posts/post_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.onOpenMenu, NotificationApi? api})
    : _api = api;

  final VoidCallback? onOpenMenu;
  final NotificationApi? _api;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationApi _api = widget._api ?? NotificationApi();

  List<AppNotification> _items = [];
  int _loadGeneration = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    final showInitial = _items.isEmpty;
    setState(() {
      _isLoading = showInitial;
      if (showInitial) {
        _error = null;
      }
    });

    try {
      final items = await _api.fetchNotifications();
      if (!mounted || generation != _loadGeneration) {
        return;
      }
      setState(() {
        _items = items;
        _isLoading = false;
        _error = null;
      });
      await NotificationScope.read(context)?.refresh();
    } on NotificationApiException catch (error) {
      _fail(generation, error.message);
    } catch (_) {
      _fail(generation, 'Could not reach the server. Check your connection.');
    }
  }

  void _fail(int generation, String message) {
    if (!mounted || generation != _loadGeneration) {
      return;
    }
    setState(() {
      _isLoading = false;
      _error = message;
    });
  }

  void _open(AppNotification item) {
    final link = AppLinkScope.read(context);
    if (item.isSet) {
      final setId = item.setId;
      if (setId == null) {
        return;
      }
      link?.open(PendingSetLink(setId: setId, notificationId: item.id));
      return;
    }

    final postId = item.postId;
    if (postId == null) {
      return;
    }

    link?.open(PendingPostLink(postId: postId, notificationId: item.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: OpenMenuButton.leading(widget.onOpenMenu),
        title: const Text('Notifications'),
      ),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _items.isEmpty) {
      return _statusList(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return _statusList(child: const Text('No notifications yet.'));
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: _items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _NotificationCard(
        item: _items[index],
        onTap: () => _open(_items[index]),
      ),
    );
  }

  Widget _statusList({required Widget child}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: constraints.maxHeight,
              child: Center(child: child),
            ),
          ],
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
    );
    final available = item.available;

    return Card(
      key: Key('notification-card-${item.id}'),
      margin: EdgeInsets.zero,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      shadowColor: AppColors.lyrics.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: available ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthorAvatar(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.actorName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: item.read
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          formatRelativeTime(item.createdAt),
                          style: timeStyle,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(item.actionLabel, style: timeStyle),
                    const SizedBox(height: 8),
                    Text(
                      available ? item.snippet : item.unavailableLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (!item.read) ...[
                const SizedBox(width: 12),
                Semantics(
                  label: 'Unread',
                  child: ExcludeSemantics(
                    child: Icon(
                      key: Key('notification-unread-${item.id}'),
                      Icons.circle,
                      size: 10,
                      color: AppColors.highlight,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
