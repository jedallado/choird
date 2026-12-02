import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:choird/models/auth_session.dart';
import 'package:choird/utils/relative_time.dart';
import 'package:choird/screens/login_screen.dart';
import 'package:choird/screens/posts/posts_screen.dart';
import 'package:choird/services/auth_api.dart';
import 'package:choird/services/auth_controller.dart';
import 'package:choird/services/auth_token_store.dart';
import 'package:choird/services/post_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AuthController.instance = null;
  });

  testWidgets('a member sees authors, likes, and no composer', (tester) async {
    var likes = 0;
    await _pumpPosts(
      tester,
      user: _user(role: 'member'),
      onRequest: (request) async {
        if (request.method == 'POST' && request.url.path.endsWith('/like')) {
          likes = 1;
          return _json({
            'data': {'likeCount': likes, 'likedByMe': true},
          });
        }
        if (request.method == 'GET' && request.url.path.endsWith('/posts')) {
          return _json({
            'data': [
              _postJson(
                likeCount: likes,
                likedByMe: likes > 0,
                commentCount: 4,
                updatedAt: '2026-12-01T10:00:01.000000Z',
              ),
            ],
          });
        }
        return http.Response('missing', 404);
      },
    );

    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
    expect(find.text('Rehearsal is at 7.'), findsOneWidget);
    expect(find.text('Edited'), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(
      find.text(
        formatRelativeTime(DateTime.parse('2026-12-01T10:00:00.000000Z')),
      ),
      findsOneWidget,
    );
    expect(find.text('0'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.byKey(const Key('post-composer')), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Post'), findsNothing);

    await tester.tap(find.byKey(const Key('feed-like-1')));
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('comments are newest first and a member can add one', (
    tester,
  ) async {
    final comments = [
      _commentJson(
        id: 2,
        body: 'Newest note',
        authorId: 9,
        createdAt: '2026-12-01T12:00:00.000000Z',
      ),
      _commentJson(
        id: 1,
        body: 'Older note',
        authorId: 8,
        createdAt: '2026-12-01T11:00:00.000000Z',
      ),
    ];

    await _pumpPosts(
      tester,
      user: _user(role: 'member'),
      onRequest: (request) async {
        final path = request.url.path;
        if (request.method == 'POST' && path.endsWith('/comments')) {
          comments.insert(
            0,
            _commentJson(
              id: 3,
              body: 'My note',
              authorId: 1,
              authorName: 'Ada',
              createdAt: '2026-12-01T13:00:00.000000Z',
            ),
          );
          return _json({'data': comments.first}, statusCode: 201);
        }
        if (request.method == 'GET' && RegExp(r'/posts/\d+$').hasMatch(path)) {
          return _json({
            'data': _postJson(
              commentCount: comments.length,
              comments: comments,
            ),
          });
        }
        if (request.method == 'GET' && path.endsWith('/posts')) {
          return _json({
            'data': [_postJson(commentCount: comments.length)],
          });
        }
        return http.Response('missing', 404);
      },
    );

    await tester.tap(find.text('Rehearsal is at 7.'));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Newest note')).dy,
      lessThan(tester.getTopLeft(find.text('Older note')).dy),
    );
    expect(find.byTooltip('Delete comment'), findsNothing);

    await tester.enterText(find.byKey(const Key('comment-body')), 'My note');
    await tester.tap(find.byKey(const Key('comment-submit')));
    await tester.pumpAndSettle();

    expect(find.text('My note'), findsWidgets);
    expect(
      tester.getTopLeft(find.text('My note')).dy,
      lessThan(tester.getTopLeft(find.text('Newest note')).dy),
    );
    expect(find.byKey(const Key('comment-delete-3')), findsOneWidget);
    expect(find.byKey(const Key('comment-delete-2')), findsNothing);
  });

  testWidgets('a manager composes and edits only their own post', (
    tester,
  ) async {
    String? createdBody;

    await _pumpPosts(
      tester,
      user: _user(id: 3, role: 'manager', name: 'Grace Hopper'),
      onRequest: (request) async {
        final path = request.url.path;
        if (request.method == 'POST' && path.endsWith('/posts')) {
          createdBody = (jsonDecode(request.body) as Map)['body'] as String;
          return _json({
            'data': _postJson(
              id: 5,
              body: createdBody!,
              authorId: 3,
              authorName: 'Grace Hopper',
              comments: const [],
            ),
          }, statusCode: 201);
        }
        if (request.method == 'GET' && RegExp(r'/posts/\d+$').hasMatch(path)) {
          return _json({
            'data': _postJson(
              authorId: 3,
              authorName: 'Grace Hopper',
              commentCount: 1,
              comments: [
                _commentJson(id: 9, body: 'Someone else', authorId: 9),
              ],
            ),
          });
        }
        if (request.method == 'GET' && path.endsWith('/posts')) {
          final posts = <Map<String, dynamic>>[
            if (createdBody != null)
              _postJson(
                id: 5,
                body: createdBody!,
                authorId: 3,
                authorName: 'Grace Hopper',
              ),
            _postJson(authorId: 3, authorName: 'Grace Hopper', commentCount: 1),
          ];
          return _json({'data': posts});
        }
        return http.Response('missing', 404);
      },
    );

    expect(find.byKey(const Key('post-composer')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('post-composer')),
      '  New post  ',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Post'));
    await tester.pumpAndSettle();

    expect(createdBody, 'New post');
    expect(find.text('New post'), findsOneWidget);

    await tester.tap(find.text('Rehearsal is at 7.'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('edit-post')), findsOneWidget);
    expect(find.byKey(const Key('delete-post')), findsOneWidget);
    expect(find.byTooltip('Delete comment'), findsNothing);
    expect(find.text('Someone else'), findsOneWidget);
    expect(find.text('Nia'), findsOneWidget);
  });

  testWidgets('an admin can delete someone else\'s comment', (tester) async {
    final comments = [_commentJson(id: 9, body: 'Remove me', authorId: 9)];

    await _pumpPosts(
      tester,
      user: _user(id: 2, role: 'admin', name: 'Admin User'),
      onRequest: (request) async {
        final path = request.url.path;
        if (request.method == 'DELETE' && path.contains('/comments/')) {
          comments.clear();
          return http.Response('', 204);
        }
        if (request.method == 'GET' && RegExp(r'/posts/\d+$').hasMatch(path)) {
          return _json({
            'data': _postJson(
              authorId: 4,
              commentCount: comments.length,
              comments: comments,
            ),
          });
        }
        if (request.method == 'GET' && path.endsWith('/posts')) {
          return _json({
            'data': [_postJson(authorId: 4, commentCount: comments.length)],
          });
        }
        return http.Response('missing', 404);
      },
    );

    await tester.tap(find.text('Rehearsal is at 7.'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('edit-post')), findsNothing);
    await tester.tap(find.byKey(const Key('comment-delete-9')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Remove me'), findsNothing);
    expect(find.text('No comments yet.'), findsOneWidget);
  });

  testWidgets('a failed load can be tried again', (tester) async {
    var fail = true;
    await _pumpPosts(
      tester,
      user: _user(role: 'member'),
      onRequest: (request) async {
        if (fail) {
          fail = false;
          return http.Response('nope', 500);
        }
        return _json({
          'data': [_postJson()],
        });
      },
    );

    expect(find.text('Failed to load posts.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Rehearsal is at 7.'), findsOneWidget);
  });
}

AuthUser _user({int id = 1, String role = 'member', String name = 'Ada'}) {
  return AuthUser(id: id, name: name, email: 'ada@example.com', role: role);
}

Future<void> _pumpPosts(
  WidgetTester tester, {
  required AuthUser user,
  required Future<http.Response> Function(http.Request request) onRequest,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final controller = AuthController(
    store: MemoryAuthTokenStore(),
    api: AuthApi(client: MockClient((request) async => http.Response('', 204))),
  );
  controller.session = AuthSession(
    token: 'token',
    expiresAt: DateTime.now().add(const Duration(days: 1)),
    user: user,
  );
  controller.isReady = true;
  AuthController.instance = controller;

  await tester.pumpWidget(
    AuthScope(
      controller: controller,
      child: MaterialApp(
        home: PostsScreen(api: PostApi(client: MockClient(onRequest))),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

http.Response _json(Object body, {int statusCode = 200}) {
  return http.Response(jsonEncode(body), statusCode);
}

Map<String, dynamic> _postJson({
  int id = 1,
  String body = 'Rehearsal is at 7.',
  int authorId = 4,
  String authorName = 'Ada Lovelace',
  int likeCount = 0,
  bool likedByMe = false,
  int commentCount = 0,
  String createdAt = '2026-12-01T10:00:00.000000Z',
  String? updatedAt,
  List<Map<String, dynamic>>? comments,
}) {
  return {
    'id': id,
    'body': body,
    'author': {'id': authorId, 'name': authorName},
    'likeCount': likeCount,
    'likedByMe': likedByMe,
    'commentCount': commentCount,
    'createdAt': createdAt,
    'updatedAt': updatedAt ?? createdAt,
    'comments': ?comments,
  };
}

Map<String, dynamic> _commentJson({
  required int id,
  required String body,
  required int authorId,
  String authorName = 'Nia',
  String createdAt = '2026-12-01T11:00:00.000000Z',
}) {
  return {
    'id': id,
    'body': body,
    'author': {'id': authorId, 'name': authorName},
    'createdAt': createdAt,
  };
}
