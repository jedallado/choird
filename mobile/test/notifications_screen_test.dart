import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:choird/models/auth_session.dart';
import 'package:choird/screens/login_screen.dart';
import 'package:choird/screens/notifications/notifications_screen.dart';
import 'package:choird/screens/posts/posts_screen.dart';
import 'package:choird/services/app_link.dart';
import 'package:choird/services/auth_api.dart';
import 'package:choird/services/auth_controller.dart';
import 'package:choird/services/auth_token_store.dart';
import 'package:choird/services/notification_api.dart';
import 'package:choird/services/notification_badge.dart';
import 'package:choird/services/post_api.dart';
import 'package:choird/widgets/open_menu_button.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    AuthController.instance = null;
  });

  testWidgets('shows posts and comments, and keeps a deleted post closed', (
    tester,
  ) async {
    final link = AppLink();
    await tester.pumpWidget(
      AppLinkScope(
        link: link,
        child: MaterialApp(
          home: NotificationsScreen(
            api: NotificationApi(
              client: MockClient(
                (request) async => http.Response(
                  jsonEncode({
                    'data': [
                      _notificationJson(
                        id: 3,
                        type: 'set_created',
                        name: 'Lin',
                        setId: 4,
                        postId: null,
                        snippet: 'Sunday Worship',
                        createdAt: '2026-12-02T13:00:00.000000Z',
                      ),
                      _notificationJson(
                        id: 4,
                        type: 'set_updated',
                        name: 'Nia',
                        postId: null,
                        snippet: 'Old set',
                        createdAt: '2026-12-02T12:30:00.000000Z',
                      ),
                      _notificationJson(
                        id: 2,
                        type: 'comment',
                        name: 'Grace Hopper',
                        snippet: 'I can bring stands.',
                        createdAt: '2026-12-02T12:00:00.000000Z',
                      ),
                      _notificationJson(
                        id: 1,
                        type: 'post',
                        name: 'Ada Lovelace',
                        postId: null,
                        snippet: 'Old note',
                        read: true,
                        createdAt: '2026-12-02T11:00:00.000000Z',
                      ),
                    ],
                  }),
                  200,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Grace Hopper'), findsOneWidget);
    expect(find.text('commented'), findsOneWidget);
    expect(find.text('I can bring stands.'), findsOneWidget);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('posted'), findsOneWidget);
    expect(find.text('This post is no longer available.'), findsOneWidget);
    expect(find.text('Lin'), findsOneWidget);
    expect(find.text('created a set'), findsOneWidget);
    expect(find.text('Sunday Worship'), findsOneWidget);
    expect(find.text('Nia'), findsOneWidget);
    expect(find.text('updated a set'), findsOneWidget);
    expect(find.text('This set is no longer available.'), findsOneWidget);
    expect(find.byKey(const Key('notification-unread-2')), findsOneWidget);
    expect(find.byIcon(Icons.person), findsNWidgets(4));

    await tester.tap(find.byKey(const Key('notification-card-1')));
    await tester.pumpAndSettle();
    expect(link.pending, isNull);

    await tester.tap(find.byKey(const Key('notification-card-4')));
    await tester.pumpAndSettle();
    expect(link.pending, isNull);

    await tester.tap(find.byKey(const Key('notification-card-2')));
    await tester.pumpAndSettle();
    final postLink = link.pending;
    expect(postLink, isA<PendingPostLink>());
    expect((postLink as PendingPostLink).postId, 9);
    expect(postLink.notificationId, 2);

    await tester.tap(find.byKey(const Key('notification-card-3')));
    await tester.pumpAndSettle();
    final setLink = link.pending;
    expect(setLink, isA<PendingSetLink>());
    expect((setLink as PendingSetLink).setId, 4);
    expect(setLink.notificationId, 3);
  });

  testWidgets('the menu button shows the unread count', (tester) async {
    final badge = NotificationBadge(api: QuietNotificationApi())..count = 3;

    await tester.pumpWidget(
      NotificationScope(
        badge: badge,
        child: MaterialApp(
          home: Scaffold(
            appBar: AppBar(leading: OpenMenuButton(onPressed: () {})),
          ),
        ),
      ),
    );

    expect(find.text('3'), findsOneWidget);
    expect(find.byTooltip('Open menu'), findsOneWidget);
  });

  testWidgets('opening a notification marks it read and shows the post', (
    tester,
  ) async {
    var markedRead = false;
    final postRequests = <String>[];
    final link = AppLink();
    final badge = NotificationBadge(
      api: NotificationApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/unread-count')) {
            return _json({
              'data': {'count': markedRead ? 0 : 1},
            });
          }
          return http.Response('missing', 404);
        }),
      ),
    );
    final controller = AuthController(
      store: MemoryAuthTokenStore(),
      api: AuthApi(
        client: MockClient((request) async => http.Response('', 204)),
      ),
    );
    controller.session = AuthSession(
      token: 'token',
      expiresAt: DateTime.now().add(const Duration(days: 1)),
      user: const AuthUser(
        id: 1,
        name: 'Nia',
        email: 'nia@example.com',
        role: 'member',
      ),
    );
    controller.isReady = true;
    AuthController.instance = controller;

    await tester.pumpWidget(
      AuthScope(
        controller: controller,
        child: NotificationScope(
          badge: badge,
          child: AppLinkScope(
            link: link,
            child: MaterialApp(
              home: PostsScreen(
                api: PostApi(
                  client: MockClient((request) async {
                    postRequests.add('${request.method} ${request.url}');
                    if (request.url.path.endsWith('/posts/9')) {
                      return _json({
                        'data': {
                          'id': 9,
                          'body': 'Call time is 6.',
                          'author': {'id': 4, 'name': 'Ada Lovelace'},
                          'likeCount': 0,
                          'likedByMe': false,
                          'commentCount': 0,
                          'createdAt': '2026-12-02T12:00:00.000000Z',
                          'updatedAt': '2026-12-02T12:00:00.000000Z',
                          'comments': [],
                        },
                      });
                    }
                    return _json({'data': []});
                  }),
                ),
                notificationApi: NotificationApi(
                  client: MockClient((request) async {
                    markedRead = request.method == 'POST';
                    return _json({
                      'data': {'id': 2, 'read': true},
                    });
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    link.open(const PendingPostLink(postId: 9, notificationId: 2));
    await tester.pumpAndSettle();

    expect(markedRead, isTrue);
    expect(find.text('Call time is 6.'), findsOneWidget);
    expect(postRequests, contains(contains('/posts/9')));
    expect(badge.count, 0);
  });
}

Map<String, dynamic> _notificationJson({
  required int id,
  required String type,
  required String name,
  required String snippet,
  required String createdAt,
  int? postId = 9,
  int? setId,
  bool read = false,
}) {
  return {
    'id': id,
    'type': type,
    'actor': {'id': 4, 'name': name},
    'postId': postId,
    'setId': setId,
    'snippet': snippet,
    'read': read,
    'createdAt': createdAt,
  };
}

http.Response _json(Object body) {
  return http.Response(jsonEncode(body), 200);
}
