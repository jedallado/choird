import 'package:flutter/material.dart';

import '../../models/post.dart';
import '../../theme/app_colors.dart';
import '../../utils/relative_time.dart';

class AuthorAvatar extends StatelessWidget {
  const AuthorAvatar({super.key, this.radius = 20});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Profile picture',
      child: ExcludeSemantics(
        child: CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.accent.withValues(alpha: 0.16),
          child: Icon(Icons.person, size: radius, color: AppColors.accent),
        ),
      ),
    );
  }
}

class PostHeader extends StatelessWidget {
  const PostHeader({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AuthorAvatar(),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                post.author.name,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(formatRelativeTime(post.createdAt), style: timeStyle),
          ],
        ),
        if (post.isEdited) ...[
          const SizedBox(height: 2),
          Text('Edited', style: timeStyle),
        ],
        const SizedBox(height: 8),
        Text(post.body, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class PostActions extends StatelessWidget {
  const PostActions({
    super.key,
    required this.post,
    required this.likeKey,
    required this.onLike,
    this.likeEnabled = true,
  });

  final Post post;
  final Key likeKey;
  final VoidCallback? onLike;
  final bool likeEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        IconButton(
          key: likeKey,
          tooltip: post.likedByMe ? 'Remove like' : 'Like',
          onPressed: likeEnabled ? onLike : null,
          icon: Icon(
            post.likedByMe ? Icons.favorite : Icons.favorite_border,
            color: post.likedByMe ? AppColors.highlight : AppColors.accent,
          ),
        ),
        Text('${post.likeCount}', style: theme.textTheme.bodyMedium),
        const SizedBox(width: 12),
        const Icon(Icons.chat_bubble_outline, color: AppColors.accent),
        const SizedBox(width: 8),
        Text('${post.commentCount}', style: theme.textTheme.bodyMedium),
      ],
    );
  }
}
