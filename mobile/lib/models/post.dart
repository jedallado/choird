class PostAuthor {
  const PostAuthor({required this.id, required this.name});

  final int id;
  final String name;

  factory PostAuthor.fromJson(Map<String, dynamic> json) {
    return PostAuthor(id: json['id'] as int, name: json['name'] as String);
  }
}

class PostComment {
  const PostComment({
    required this.id,
    required this.body,
    required this.author,
    required this.createdAt,
  });

  final int id;
  final String body;
  final PostAuthor author;
  final DateTime createdAt;

  factory PostComment.fromJson(Map<String, dynamic> json) {
    return PostComment(
      id: json['id'] as int,
      body: json['body'] as String,
      author: PostAuthor.fromJson(json['author'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  static List<PostComment> listFromJson(Object? value) {
    if (value is! List) {
      throw const FormatException('Expected a list of comments.');
    }

    final comments = value
        .cast<Map<String, dynamic>>()
        .map(PostComment.fromJson)
        .toList();
    comments.sort((a, b) {
      final byTime = b.createdAt.compareTo(a.createdAt);
      if (byTime != 0) {
        return byTime;
      }
      return b.id.compareTo(a.id);
    });
    return comments;
  }
}

class PostLikeState {
  const PostLikeState({required this.likeCount, required this.likedByMe});

  final int likeCount;
  final bool likedByMe;

  factory PostLikeState.fromJson(Map<String, dynamic> json) {
    return PostLikeState(
      likeCount: json['likeCount'] as int,
      likedByMe: json['likedByMe'] as bool,
    );
  }
}

class Post {
  const Post({
    required this.id,
    required this.body,
    required this.author,
    required this.likeCount,
    required this.likedByMe,
    required this.commentCount,
    required this.createdAt,
    required this.updatedAt,
    this.comments,
  });

  final int id;
  final String body;
  final PostAuthor author;
  final int likeCount;
  final bool likedByMe;
  final int commentCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<PostComment>? comments;

  bool get isEdited => updatedAt.isAfter(createdAt);

  Post copyWith({
    String? body,
    int? likeCount,
    bool? likedByMe,
    int? commentCount,
    DateTime? updatedAt,
    List<PostComment>? comments,
  }) {
    return Post(
      id: id,
      body: body ?? this.body,
      author: author,
      likeCount: likeCount ?? this.likeCount,
      likedByMe: likedByMe ?? this.likedByMe,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      comments: comments ?? this.comments,
    );
  }

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'] as int,
      body: json['body'] as String,
      author: PostAuthor.fromJson(json['author'] as Map<String, dynamic>),
      likeCount: json['likeCount'] as int,
      likedByMe: json['likedByMe'] as bool,
      commentCount: json['commentCount'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      comments: json['comments'] == null
          ? null
          : PostComment.listFromJson(json['comments']),
    );
  }
}
