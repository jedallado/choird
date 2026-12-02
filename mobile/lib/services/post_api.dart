import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/post.dart';
import 'api_headers.dart';

class PostApiException implements Exception {
  PostApiException(this.message, {this.statusCode, this.unauthorized = false});

  final String message;
  final int? statusCode;
  final bool unauthorized;

  @override
  String toString() => message;
}

class PostApi {
  PostApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<Post>> fetchPosts() async {
    final response = await _send(
      () async => _client.get(
        Uri.parse(ApiConfig.postsUrl),
        headers: await apiHeaders(),
      ),
    );
    await _ensureOk(response, ok: {200}, fallback: 'Failed to load posts.');
    return _dataList(response).map(Post.fromJson).toList();
  }

  Future<Post> fetchPost(int id) async {
    final response = await _send(
      () async => _client.get(
        Uri.parse(ApiConfig.postUrl(id)),
        headers: await apiHeaders(),
      ),
    );
    await _ensureOk(response, ok: {200}, fallback: 'Failed to load the post.');
    return Post.fromJson(_dataMap(response));
  }

  Future<Post> createPost(String body) async {
    final response = await _send(
      () async => _client.post(
        Uri.parse(ApiConfig.postsUrl),
        headers: await _jsonHeaders(),
        body: jsonEncode({'body': body}),
      ),
    );
    await _ensureOk(
      response,
      ok: {201, 200},
      fallback: 'Could not create the post.',
    );
    return Post.fromJson(_dataMap(response));
  }

  Future<Post> updatePost(int id, String body) async {
    final response = await _send(
      () async => _client.put(
        Uri.parse(ApiConfig.postUrl(id)),
        headers: await _jsonHeaders(),
        body: jsonEncode({'body': body}),
      ),
    );
    await _ensureOk(
      response,
      ok: {200},
      fallback: 'Could not update the post.',
    );
    return Post.fromJson(_dataMap(response));
  }

  Future<void> deletePost(int id) async {
    final response = await _send(
      () async => _client.delete(
        Uri.parse(ApiConfig.postUrl(id)),
        headers: await apiHeaders(),
      ),
    );
    await _ensureOk(
      response,
      ok: {204, 200},
      fallback: 'Could not delete the post.',
    );
  }

  Future<PostComment> createComment(int postId, String body) async {
    final response = await _send(
      () async => _client.post(
        Uri.parse(ApiConfig.postCommentsUrl(postId)),
        headers: await _jsonHeaders(),
        body: jsonEncode({'body': body}),
      ),
    );
    await _ensureOk(
      response,
      ok: {201, 200},
      fallback: 'Could not add the comment.',
    );
    return PostComment.fromJson(_dataMap(response));
  }

  Future<void> deleteComment(int postId, int commentId) async {
    final response = await _send(
      () async => _client.delete(
        Uri.parse(ApiConfig.postCommentUrl(postId, commentId)),
        headers: await apiHeaders(),
      ),
    );
    await _ensureOk(
      response,
      ok: {204, 200},
      fallback: 'Could not delete the comment.',
    );
  }

  Future<PostLikeState> like(int postId) async {
    final response = await _send(
      () async => _client.post(
        Uri.parse(ApiConfig.postLikeUrl(postId)),
        headers: await apiHeaders(),
      ),
    );
    await _ensureOk(response, ok: {200}, fallback: 'Could not like the post.');
    return PostLikeState.fromJson(_dataMap(response));
  }

  Future<PostLikeState> unlike(int postId) async {
    final response = await _send(
      () async => _client.delete(
        Uri.parse(ApiConfig.postLikeUrl(postId)),
        headers: await apiHeaders(),
      ),
    );
    await _ensureOk(
      response,
      ok: {200},
      fallback: 'Could not remove the like.',
    );
    return PostLikeState.fromJson(_dataMap(response));
  }

  Future<Map<String, String>> _jsonHeaders() async {
    return {...await apiHeaders(), 'Content-Type': 'application/json'};
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } on PostApiException {
      rethrow;
    } catch (_) {
      throw PostApiException(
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
      throw PostApiException(
        'Your session has expired. Sign in again.',
        statusCode: response.statusCode,
        unauthorized: true,
      );
    }

    if (!ok.contains(response.statusCode)) {
      throw PostApiException(
        _message(response) ?? fallback,
        statusCode: response.statusCode,
      );
    }
  }

  Map<String, dynamic> _dataMap(http.Response response) {
    final decoded = _decode(response);
    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw PostApiException('Unexpected response format from the server.');
    }
    return data;
  }

  List<Map<String, dynamic>> _dataList(http.Response response) {
    final decoded = _decode(response);
    final data = decoded['data'];
    if (data is! List) {
      throw PostApiException('Unexpected response format from the server.');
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
      throw PostApiException('Unexpected response format from the server.');
    }

    throw PostApiException('Unexpected response format from the server.');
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

      final errors = decoded['errors'];
      if (errors is Map) {
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty && value.first is String) {
            return value.first as String;
          }
        }
      }
    } catch (_) {
      return null;
    }

    return null;
  }
}
