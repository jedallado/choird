import 'package:flutter/material.dart';

import '../../models/auth_session.dart';
import '../../models/post.dart';
import '../../services/post_api.dart';
import '../../utils/relative_time.dart';
import '../login_screen.dart';
import 'edit_post_screen.dart';
import 'post_widgets.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.post, required this.api});

  final Post post;
  final PostApi api;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late Post _post = widget.post;
  final TextEditingController _commentController = TextEditingController();

  bool _loadingComments = true;
  bool _busy = false;
  String? _loadError;
  String? _commentError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loadingComments = _post.comments == null;
      _loadError = null;
    });

    try {
      final post = await widget.api.fetchPost(_post.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _post = post;
        _loadingComments = false;
        _loadError = null;
      });
    } on PostApiException catch (error) {
      if (!mounted) {
        return;
      }
      if (error.statusCode == 404) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _loadingComments = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingComments = false;
        _loadError = 'Could not reach the server. Check your connection.';
      });
    }
  }

  Future<void> _toggleLike() async {
    await _run(() async {
      final state = _post.likedByMe
          ? await widget.api.unlike(_post.id)
          : await widget.api.like(_post.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _post = _post.copyWith(
          likeCount: state.likeCount,
          likedByMe: state.likedByMe,
        );
      });
    });
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<Post>(
      MaterialPageRoute(
        builder: (context) => EditPostScreen(post: _post, api: widget.api),
      ),
    );
    if (!mounted || updated == null) {
      return;
    }
    setState(() {
      _post = updated;
    });
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete post?'),
          content: const Text('This post and its comments will be removed.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    await _run(() async {
      await widget.api.deletePost(_post.id);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    });
  }

  Future<void> _addComment() async {
    final body = _commentController.text.trim();
    if (body.isEmpty || _busy) {
      return;
    }

    setState(() {
      _busy = true;
      _commentError = null;
    });

    try {
      final comment = await widget.api.createComment(_post.id, body);
      if (!mounted) {
        return;
      }
      _commentController.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _busy = false;
        _post = _post.copyWith(
          commentCount: _post.commentCount + 1,
          comments: [comment, ..._post.comments ?? const []],
        );
      });
    } on PostApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _commentError = error.message;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _commentError = 'Could not reach the server. Check your connection.';
      });
    }
  }

  Future<void> _deleteComment(PostComment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete comment?'),
          content: const Text('This comment will be removed.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    await _run(() async {
      await widget.api.deleteComment(_post.id, comment.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _post = _post.copyWith(
          commentCount: _post.commentCount > 0 ? _post.commentCount - 1 : 0,
          comments: [
            for (final item in _post.comments ?? const <PostComment>[])
              if (item.id != comment.id) item,
          ],
        );
      });
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
    });
    try {
      await action();
    } on PostApiException catch (error) {
      if (!mounted) {
        return;
      }
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Could not reach the server. Check your connection.');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  bool _canDeleteComment(AuthUser user, PostComment comment) {
    return user.isAdmin || comment.author.id == user.id;
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).session?.user;
    final canManage =
        user != null && user.canLead && user.id == _post.author.id;
    final comments = _post.comments;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Post'),
        actions: [
          if (canManage)
            IconButton(
              key: const Key('edit-post'),
              tooltip: 'Edit post',
              onPressed: _busy ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (canManage)
            IconButton(
              key: const Key('delete-post'),
              tooltip: 'Delete post',
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  PostHeader(post: _post),
                  PostActions(
                    post: _post,
                    likeKey: Key('detail-like-${_post.id}'),
                    likeEnabled: !_busy,
                    onLike: _toggleLike,
                  ),
                  const Divider(),
                  if (_loadingComments)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_loadError != null && comments == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Text(_loadError!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _load,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    )
                  else if (comments == null || comments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('No comments yet.')),
                    )
                  else
                    for (final comment in comments)
                      _CommentTile(
                        comment: comment,
                        canDelete:
                            user != null && _canDeleteComment(user, comment),
                        onDelete: _busy ? null : () => _deleteComment(comment),
                      ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('comment-body'),
                          controller: _commentController,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: 1000,
                          textInputAction: TextInputAction.send,
                          decoration: const InputDecoration(
                            hintText: 'Write a comment',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onSubmitted: (_) => _addComment(),
                        ),
                      ),
                      IconButton(
                        key: const Key('comment-submit'),
                        tooltip: 'Add comment',
                        onPressed: _busy ? null : _addComment,
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                  if (_commentError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _commentError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.canDelete,
    required this.onDelete,
  });

  final PostComment comment;
  final bool canDelete;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AuthorAvatar(radius: 16),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  comment.author.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                formatRelativeTime(comment.createdAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              if (canDelete)
                IconButton(
                  key: Key('comment-delete-${comment.id}'),
                  tooltip: 'Delete comment',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(comment.body),
        ],
      ),
    );
  }
}
