class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.actorName,
    required this.postId,
    required this.setId,
    required this.snippet,
    required this.read,
    required this.createdAt,
  });

  final int id;
  final String type;
  final String actorName;
  final int? postId;
  final int? setId;
  final String snippet;
  final bool read;
  final DateTime createdAt;

  bool get isPost => type == 'post';

  bool get isSet => type == 'set_created' || type == 'set_updated';

  bool get available => isSet ? setId != null : postId != null;

  String get actionLabel {
    switch (type) {
      case 'post':
        return 'posted';
      case 'set_created':
        return 'created a set';
      case 'set_updated':
        return 'updated a set';
      default:
        return 'commented';
    }
  }

  String get unavailableLabel => isSet
      ? 'This set is no longer available.'
      : 'This post is no longer available.';

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final actor = json['actor'];
    final name = actor is Map ? actor['name'] : null;

    return AppNotification(
      id: json['id'] as int,
      type: json['type'] as String,
      actorName: name is String && name.isNotEmpty ? name : 'Someone',
      postId: json['postId'] as int?,
      setId: json['setId'] as int?,
      snippet: json['snippet'] as String? ?? '',
      read: json['read'] == true,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
