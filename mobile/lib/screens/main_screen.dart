import 'dart:async';

import 'package:flutter/material.dart';

import '../services/app_link.dart';
import '../services/notification_api.dart';
import '../services/notification_badge.dart';
import '../services/post_api.dart';
import '../theme/app_colors.dart';
import 'notifications/notifications_screen.dart';
import 'posts/posts_screen.dart';
import 'scheduled/scheduled_screen.dart';
import 'settings/settings_screen.dart';
import 'songs/song_list_screen.dart';

enum AppMenuSection { home, posts, notifications, settings }

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, this.postApi, this.notificationApi});

  final PostApi? postApi;
  final NotificationApi? notificationApi;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  AppMenuSection _section = AppMenuSection.home;
  int _tabIndex = 0;

  static const _tabs = [
    (
      label: 'Songs',
      icon: Icons.music_note_outlined,
      selectedIcon: Icons.music_note,
    ),
    (
      label: 'Set Lists',
      icon: Icons.calendar_today_outlined,
      selectedIcon: Icons.calendar_today,
    ),
  ];

  void _openMenu() {
    unawaited(NotificationScope.read(context)?.refresh());
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pending = AppLinkScope.maybeOf(context)?.pending;
    if (pending is PendingPostLink) {
      if (_section == AppMenuSection.posts) {
        return;
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _section == AppMenuSection.posts) {
          return;
        }
        if (AppLinkScope.maybeOf(context)?.pending is! PendingPostLink) {
          return;
        }
        setState(() {
          _section = AppMenuSection.posts;
        });
      });
      return;
    }

    if (pending is! PendingSetLink || _showingSetLists) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _showingSetLists) {
        return;
      }
      if (AppLinkScope.maybeOf(context)?.pending is! PendingSetLink) {
        return;
      }
      setState(() {
        _section = AppMenuSection.home;
        _tabIndex = 1;
      });
    });
  }

  bool get _showingSetLists =>
      _section == AppMenuSection.home && _tabIndex == 1;

  void _selectSection(AppMenuSection section) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _section = section;
    });
  }

  @override
  Widget build(BuildContext context) {
    final showHome = _section == AppMenuSection.home;

    return Scaffold(
      key: _scaffoldKey,
      drawer: _AppDrawer(section: _section, onSelected: _selectSection),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: !showHome,
            child: IndexedStack(
              index: _tabIndex,
              children: [
                SongListScreen(onOpenMenu: _openMenu),
                ScheduledScreen(
                  onOpenMenu: _openMenu,
                  listenForLinks: showHome && _tabIndex == 1,
                  notificationApi: widget.notificationApi,
                ),
              ],
            ),
          ),
          if (_section == AppMenuSection.posts)
            PostsScreen(
              onOpenMenu: _openMenu,
              api: widget.postApi,
              notificationApi: widget.notificationApi,
            ),
          if (_section == AppMenuSection.notifications)
            NotificationsScreen(
              onOpenMenu: _openMenu,
              api: widget.notificationApi,
            ),
          if (_section == AppMenuSection.settings)
            SettingsScreen(onOpenMenu: _openMenu),
        ],
      ),
      bottomNavigationBar: showHome
          ? NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _tabIndex = index;
                });
              },
              destinations: [
                for (final tab in _tabs)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selectedIcon),
                    label: tab.label,
                  ),
              ],
            )
          : null,
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer({required this.section, required this.onSelected});

  final AppMenuSection section;
  final ValueChanged<AppMenuSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationDrawer(
      backgroundColor: AppColors.background,
      selectedIndex: section.index,
      onDestinationSelected: (index) {
        Navigator.pop(context);
        onSelected(AppMenuSection.values[index]);
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 28, 16, 16),
          child: Text(
            'Choird',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: Text('Home'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.article_outlined),
          selectedIcon: Icon(Icons.article),
          label: Text('Posts'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.notifications_outlined),
          selectedIcon: Icon(Icons.notifications),
          label: Text('Notifications'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: Text('Settings'),
        ),
      ],
    );
  }
}
