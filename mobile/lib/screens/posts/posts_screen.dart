import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/post.dart';
import '../../services/app_link.dart';
import '../../services/notification_api.dart';
import '../../services/notification_badge.dart';
import '../../services/post_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/open_menu_button.dart';
import '../login_screen.dart';
import 'post_detail_screen.dart';
import 'post_widgets.dart';

class PostsScreen extends StatefulWidget {
  const PostsScreen({
    super.key,
    this.onOpenMenu,
    PostApi? api,
    NotificationApi? notificationApi,
  }) : _api = api,
       _notificationApi = notificationApi;

  final VoidCallback? onOpenMenu;
  final PostApi? _api;
  final NotificationApi? _notificationApi;

  @override
  State<PostsScreen> createState() => _PostsScreenState();
}

class _PostsScreenState extends State<PostsScreen> {
  late final PostApi _api = widget._api ?? PostApi();
  late final NotificationApi _notificationApi =
      widget._notificationApi ?? NotificationApi();
  final TextEditingController _composer = TextEditingController();

  List<Post> _posts = [];
  int _loadGeneration = 0;
  bool _isLoading = true;
  bool _isPosting = false;
  final Set<int> _likingIds = {};
  String? _error;
  String? _composerError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppLinkScope.maybeOf(context);
    final pending = scope?.pending;
    if (pending is! PendingPostLink) {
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

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    final showInitial = _posts.isEmpty;
    setState(() {
      _isLoading = showInitial;
      if (showInitial) {
        _error = null;
      }
    });

    try {
      final posts = await _api.fetchPosts();
      if (!mounted || generation != _loadGeneration) {
        return;
      }
      setState(() {
        _posts = posts;
        _isLoading = false;
        _error = null;
      });
    } on PostApiException catch (error) {
      _failLoad(generation, error.message);
    } catch (_) {
      _failLoad(
        generation,
        'Could not reach the server. Check your connection.',
      );
    }
  }

  void _failLoad(int generation, String message) {
    if (!mounted || generation != _loadGeneration) {
      return;
    }
    setState(() {
      _isLoading = false;
      if (_posts.isEmpty) {
        _error = message;
      }
    });
    if (_posts.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _createPost() async {
    final body = _composer.text.trim();
    if (body.isEmpty || _isPosting) {
      return;
    }

    setState(() {
      _isPosting = true;
      _composerError = null;
    });

    try {
      await _api.createPost(body);
      if (!mounted) {
        return;
      }
      _composer.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _isPosting = false;
      });
      await _load();
    } on PostApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isPosting = false;
        _composerError = error.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isPosting = false;
        _composerError = 'Could not reach the server. Check your connection.';
      });
    }
  }

  Future<void> _toggleLike(Post post) async {
    if (_likingIds.contains(post.id)) {
      return;
    }
    setState(() {
      _likingIds.add(post.id);
    });

    try {
      final state = post.likedByMe
          ? await _api.unlike(post.id)
          : await _api.like(post.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _likingIds.remove(post.id);
        _posts = [
          for (final item in _posts)
            if (item.id == post.id)
              item.copyWith(
                likeCount: state.likeCount,
                likedByMe: state.likedByMe,
              )
            else
              item,
        ];
      });
    } on PostApiException catch (error) {
      _stopLiking(post.id, error.message);
    } catch (_) {
      _stopLiking(
        post.id,
        'Could not reach the server. Check your connection.',
      );
    }
  }

  void _stopLiking(int postId, String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _likingIds.remove(postId);
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openFromLink(PendingPostLink link) async {
    final notificationId = link.notificationId;
    if (notificationId != null) {
      try {
        await _notificationApi.markRead(notificationId);
        if (mounted) {
          unawaited(NotificationScope.read(context)?.refresh());
        }
      } catch (_) {
        // Opening the post still continues when marking it read fails.
      }
    }

    try {
      final post = await _api.fetchPost(link.postId);
      if (!mounted) {
        return;
      }
      await _openPost(post);
    } on PostApiException catch (error) {
      if (!mounted) {
        return;
      }
      final message = error.statusCode == 404
          ? 'This post is no longer available.'
          : error.message;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openPost(Post post) async {
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => PostDetailScreen(post: post, api: _api),
      ),
    );
    if (!mounted) {
      return;
    }
    if (deleted == true) {
      setState(() {
        _posts = [
          for (final item in _posts)
            if (item.id != post.id) item,
        ];
      });
    }
    await _load();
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

  Widget _buildList() {
    if (_isLoading && _posts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _posts.isEmpty) {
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

    if (_posts.isEmpty) {
      return _statusList(child: const Text('No posts yet.'));
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: _posts.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final post = _posts[index];
        return Card(
          key: Key('post-card-${post.id}'),
          margin: EdgeInsets.zero,
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 1,
          shadowColor: AppColors.lyrics.withValues(alpha: 0.16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => _openPost(post),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: PostHeader(post: post),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 8, 4),
                child: PostActions(
                  post: post,
                  likeKey: Key('feed-like-${post.id}'),
                  likeEnabled: !_likingIds.contains(post.id),
                  onLike: () => _toggleLike(post),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).session?.user;
    final canCompose = user?.canLead ?? false;

    return Scaffold(
      appBar: AppBar(
        leading: OpenMenuButton.leading(widget.onOpenMenu),
        title: const Text('Posts'),
      ),
      body: Column(
        children: [
          if (canCompose)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('post-composer'),
                    controller: _composer,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: 5000,
                    enabled: !_isPosting,
                    decoration: const InputDecoration(
                      hintText: 'Write a post',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (_composerError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _composerError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: _isPosting ? null : _createPost,
                      child: Text(_isPosting ? 'Posting…' : 'Post'),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(onRefresh: _load, child: _buildList()),
          ),
        ],
      ),
    );
  }
}
