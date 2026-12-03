import 'dart:io';

import 'package:flutter/foundation.dart';

import 'api_config.local.dart';

class ApiConfig {
  static const String _productionBaseUrl =
      'https://choird-production.up.railway.app';

  static String get baseUrl {
    if (kReleaseMode) {
      return _productionBaseUrl;
    }

    if (localApiBaseUrl != null && localApiBaseUrl!.isNotEmpty) {
      return localApiBaseUrl!;
    }

    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }

    return 'http://127.0.0.1:8000';
  }

  static String get loginUrl => '$baseUrl/api/login';

  static String get logoutUrl => '$baseUrl/api/logout';

  static String get userUrl => '$baseUrl/api/user';

  static String get songsUrl => '$baseUrl/api/songs';

  static String songUrl(int id) => '$songsUrl/$id';

  static String get setsUrl => '$baseUrl/api/sets';

  static String get postsUrl => '$baseUrl/api/posts';

  static String postUrl(int id) => '$postsUrl/$id';

  static String postCommentsUrl(int postId) => '${postUrl(postId)}/comments';

  static String postCommentUrl(int postId, int commentId) {
    return '${postCommentsUrl(postId)}/$commentId';
  }

  static String postLikeUrl(int postId) => '${postUrl(postId)}/like';

  static String get notificationsUrl => '$baseUrl/api/notifications';

  static String get notificationUnreadCountUrl =>
      '$notificationsUrl/unread-count';

  static String notificationReadUrl(int id) => '$notificationsUrl/$id/read';

  static String get deviceTokensUrl => '$baseUrl/api/device-tokens';
}
