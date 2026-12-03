class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.actorName,
    required this.postId,
    required this.snippet,
    required this.read,
    required this.createdAt,
  });

  final int id;
  final String type;
  final String actorName;
  final int? postId;
  final String snippet;
  final bool read;
  final DateTime createdAt;

  bool get isPost => type == 'post';

  bool get available => postId != null;

  String get actionLabel => isPost ? 'posted' : 'commented';

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'];
    final name = actor is Map ? actor['name'] : null;

    return AppNotification(
      id: json['id'] as int,
      type: json['type'] as String,
      actorName: name is String && name.isNotEmpty ? name : 'Someone',
      postId: json['postId'] as int?,
      snippet: json['snippet'] as String? ?? '',
      read: json['read'] == true,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
