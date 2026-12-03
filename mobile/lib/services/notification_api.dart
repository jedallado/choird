import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/app_notification.dart';
import 'api_headers.dart';

class NotificationApiException implements Exception {
  NotificationApiException(
    this.message, {
    this.statusCode,
    this.unauthorized = false,
  });

  final String message;
  final int? statusCode;
  final bool unauthorized;

  @override
  String toString() => message;
}

class NotificationApi {
  NotificationApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<AppNotification>> fetchNotifications() async {
    final response = await _send(
      () async => _client.get(
        Uri.parse(ApiConfig.notificationsUrl),
        headers: await apiHeaders(),
      ),
    );
    await _ensureOk(
      response,
      ok: {200},
      fallback: 'Failed to load notifications.',
    );
    return _dataList(response).map(AppNotification.fromJson).toList();
  }

  Future<int> fetchUnreadCount() async {
    final response = await _send(
      () async => _client.get(
        Uri.parse(ApiConfig.notificationUnreadCountUrl),
        headers: await apiHeaders(),
      ),
    );
    await _ensureOk(
      response,
      ok: {200},
      fallback: 'Failed to load notifications.',
    );
    final count = _dataMap(response)['count'];
    if (count is! int) {
      throw NotificationApiException(
        'Unexpected response format from the server.',
      );
    }
    return count;
  }

  Future<void> markRead(int id) async {
    final response = await _send(
      () async => _client.post(
        Uri.parse(ApiConfig.notificationReadUrl(id)),
        headers: await _jsonHeaders(),
      ),
    );
    await _ensureOk(
      response,
      ok: {200},
      fallback: 'Could not update the notification.',
    );
  }

  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    final response = await _send(
      () async => _client.post(
        Uri.parse(ApiConfig.deviceTokensUrl),
        headers: await _jsonHeaders(),
        body: jsonEncode({'token': token, 'platform': platform}),
      ),
    );
    await _ensureOk(
      response,
      ok: {200, 201},
      fallback: 'Could not register this phone for notifications.',
    );
  }

  Future<void> deleteDeviceToken(String token) async {
    final response = await _send(
      () async => _client.delete(
        Uri.parse(ApiConfig.deviceTokensUrl),
        headers: await _jsonHeaders(),
        body: jsonEncode({'token': token}),
      ),
    );
    await _ensureOk(
      response,
      ok: {204},
      fallback: 'Could not remove this phone from notifications.',
    );
  }

  Future<Map<String, String>> _jsonHeaders() async {
    return {...await apiHeaders(), 'Content-Type': 'application/json'};
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } on NotificationApiException {
      rethrow;
    } catch (_) {
      throw NotificationApiException(
        'Could not reach the server. Check your connection.',
      );
    }
  }

  Future<void> _ensureOk(
    http.Response response, {
    required Set<int> ok,
    required String fallback,
  }) async {
    if (await sessionWasRejected(response)) {
      throw NotificationApiException(
        'Your session has expired. Sign in again.',
        statusCode: response.statusCode,
        unauthorized: true,
      );
    }

    if (!ok.contains(response.statusCode)) {
      throw NotificationApiException(
        _message(response) ?? fallback,
        statusCode: response.statusCode,
      );
    }
  }

  Map<String, dynamic> _dataMap(http.Response response) {
    final data = _decode(response)['data'];
    if (data is! Map<String, dynamic>) {
      throw NotificationApiException(
        'Unexpected response format from the server.',
      );
    }
    return data;
  }

  List<Map<String, dynamic>> _dataList(http.Response response) {
    final data = _decode(response)['data'];
    if (data is! List) {
      throw NotificationApiException(
        'Unexpected response format from the server.',
      );
    }
    return data.cast<Map<String, dynamic>>();
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      throw NotificationApiException(
        'Unexpected response format from the server.',
      );
    }

    throw NotificationApiException(
      'Unexpected response format from the server.',
    );
  }

  String? _message(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      final message = decoded['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
    } catch (_) {
      return null;
    }

    return null;
  }
}

class QuietNotificationApi extends NotificationApi {
  @override
  Future<List<AppNotification>> fetchNotifications() async => const [];

  @override
  Future<int> fetchUnreadCount() async => 0;

  @override
  Future<void> markRead(int id) async {}

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> deleteDeviceToken(String token) async {}
}
