import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/set_list.dart';
import '../../services/app_link.dart';
import '../../services/notification_api.dart';
import '../../services/notification_badge.dart';
import '../../services/set_repository.dart';
import '../../utils/schedule_format.dart';
import '../../widgets/open_menu_button.dart';
import 'set_detail_screen.dart';

class ScheduledScreen extends StatefulWidget {
  const ScheduledScreen({
    super.key,
    this.onOpenMenu,
    this.listenForLinks = true,
    SetRepository? repository,
    NotificationApi? notificationApi,
  }) : _repository = repository,
       _notificationApi = notificationApi;

  final VoidCallback? onOpenMenu;
  final bool listenForLinks;
  final SetRepository? _repository;
  final NotificationApi? _notificationApi;

  @override
  State<ScheduledScreen> createState() => _ScheduledScreenState();
}

class _ScheduledScreenState extends State<ScheduledScreen> {
  late final SetRepository _repository = widget._repository ?? SetRepository();
  late final NotificationApi _notificationApi =
      widget._notificationApi ?? NotificationApi();

  List<SetList> _sets = [];
  DateTime? _lastSyncedAt;
  int _loadGeneration = 0;
  bool _isLoading = true;
  bool _isSyncing = false;
  bool _isOpeningSet = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadLocalSets();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _consumeSetLink();
  }

  @override
  void didUpdateWidget(ScheduledScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _consumeSetLink();
  }

  void _consumeSetLink() {
    final scope = AppLinkScope.maybeOf(context);
    if (!widget.listenForLinks) {
      return;
    }

    final pending = scope?.pending;
    if (pending is! PendingSetLink) {
      return;
    }
    scope?.take();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _openFromLink(pending);
    });
  }

  Future<void> _loadLocalSets() async {
    final generation = ++_loadGeneration;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final sets = await _repository.getLocalSets();
      final lastSyncedAt = await _repository.getLastSyncedAt();
      if (!mounted || generation != _loadGeneration) {
        return;
      }

      setState(() {
        _sets = sets;
        _lastSyncedAt = lastSyncedAt;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) {
        return;
      }

      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openFromLink(PendingSetLink link) async {
    final generation = ++_loadGeneration;
    setState(() {
      _isOpeningSet = true;
    });

    try {
      final notificationId = link.notificationId;
      if (notificationId != null) {
        try {
          await _notificationApi.markRead(notificationId);
          if (mounted) {
            unawaited(NotificationScope.read(context)?.refresh());
          }
        } catch (_) {
          // Opening the set still continues when marking it read fails.
        }
      }

      List<SetList> sets;
      DateTime? lastSyncedAt = _lastSyncedAt;
      try {
        sets = await _repository.syncSets();
        lastSyncedAt = await _repository.getLastSyncedAt();
      } catch (_) {
        try {
          sets = await _repository.getLocalSets();
        } catch (_) {
          sets = _sets;
        }
      }

      if (!mounted || generation != _loadGeneration) {
        return;
      }

      setState(() {
        _sets = sets;
        _lastSyncedAt = lastSyncedAt;
        _isLoading = false;
        _loadError = null;
      });

      SetList? set;
      for (final item in sets) {
        if (item.id == link.setId) {
          set = item;
          break;
        }
      }

      if (set == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This set is no longer available.')),
        );
        return;
      }

      _openSetDetail(set);
    } finally {
      if (mounted && generation == _loadGeneration) {
        setState(() {
          _isOpeningSet = false;
        });
      }
    }
  }

  Future<void> _syncSets() async {
    if (_isSyncing) {
      return;
    }

    setState(() {
      _isSyncing = true;
    });

    try {
      final sets = await _repository.syncSets();
      final lastSyncedAt = await _repository.getLastSyncedAt();
      if (!mounted) {
        return;
      }

      setState(() {
        _sets = sets;
        _lastSyncedAt = lastSyncedAt;
        _loadError = null;
        _isSyncing = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Set lists synced.')));
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSyncing = false;
      });

      final message = error.toString();
      if (_sets.isEmpty) {
        setState(() {
          _loadError = message;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not sync set lists. $message')),
        );
      }
    }
  }

  String _formatLastSyncedAt(DateTime syncedAt) {
    final local = syncedAt.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }

  void _openSetDetail(SetList setList) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SetDetailScreen(setList: setList),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null && _sets.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.6,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 16),
                    Text(_loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _isSyncing ? null : _syncSets,
                      child: Text(_isSyncing ? 'Syncing…' : 'Sync set lists'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (_sets.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.6,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_download_outlined, size: 48),
                    const SizedBox(height: 16),
                    const Text(
                      'Connect once to download set lists for offline use.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _isSyncing ? null : _syncSets,
                      child: Text(_isSyncing ? 'Syncing…' : 'Sync set lists'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _sets.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final set = _sets[index];
        final songCount = set.setSongs.length;
        final songLabel = songCount == 1 ? '1 song' : '$songCount songs';

        return ListTile(
          title: Text(set.displayName),
          subtitle: Text(
            '${formatScheduledFor(context, set.scheduledFor)} · $songLabel',
          ),
          onTap: () => _openSetDetail(set),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: OpenMenuButton.leading(widget.onOpenMenu),
        title: const Text('Set Lists'),
        actions: [
          if (_isSyncing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Sync set lists',
              onPressed: _syncSets,
              icon: const Icon(Icons.sync),
            ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              if (_lastSyncedAt != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Last synced: ${_formatLastSyncedAt(_lastSyncedAt!)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _syncSets,
                  child: _buildBody(),
                ),
              ),
            ],
          ),
          if (_isOpeningSet)
            const Positioned.fill(
              child: AbsorbPointer(
                child: ColoredBox(
                  color: Color(0x66000000),
                  child: Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Opening set list…'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
