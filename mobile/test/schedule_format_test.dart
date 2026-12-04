import 'dart:async';
import 'dart:convert';

import 'package:choird/database/app_database.dart';
import 'package:choird/models/set_list.dart';
import 'package:choird/screens/scheduled/scheduled_screen.dart';
import 'package:choird/screens/scheduled/set_detail_screen.dart';
import 'package:choird/services/app_link.dart';
import 'package:choird/services/notification_api.dart';
import 'package:choird/services/set_api.dart';
import 'package:choird/services/set_local_store.dart';
import 'package:choird/services/set_repository.dart';
import 'package:choird/services/song_api.dart';
import 'package:choird/services/song_local_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SetList setList({
    required int id,
    required String name,
    required DateTime scheduledFor,
  }) {
    return SetList(
      id: id,
      name: name,
      scheduledFor: scheduledFor,
      createdByUserId: 1,
      setSongs: const [],
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 2),
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('set list shows the admin clock time, not the phone offset', (
    tester,
  ) async {
    final database = AppDatabase.memory();
    addTearDown(database.close);

    await SetLocalStore(database).replaceAll([
      setList(
        id: 1,
        name: 'December 6 Sunday (1st Mass)',
        scheduledFor: DateTime.parse('2026-12-06T06:30:00.000000Z'),
      ),
      setList(
        id: 2,
        name: "John's Birthday Mass",
        scheduledFor: DateTime.parse('2026-08-05T11:00:00.000000Z'),
      ),
      setList(
        id: 3,
        name: 'August 2 Sunday (2nd Mass)',
        scheduledFor: DateTime.parse('2026-08-02T06:00:00.000000Z'),
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: ScheduledScreen(
          repository: SetRepository(
            api: SetApi(
              client: MockClient((request) async => http.Response('', 500)),
            ),
            localStore: SetLocalStore(database),
            songApi: SongApi(
              client: MockClient((request) async => http.Response('', 500)),
            ),
            songLocalStore: SongLocalStore(database),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sun, Dec 6 · 6:30 AM · 0 songs'), findsOneWidget);
    expect(find.text('Wed, Aug 5 · 11:00 AM · 0 songs'), findsOneWidget);
    expect(find.text('Sun, Aug 2 · 6:00 AM · 0 songs'), findsOneWidget);
    expect(find.textContaining('2:30 PM'), findsNothing);
    expect(find.textContaining('7:00 PM'), findsNothing);
    expect(find.textContaining('2:00 PM'), findsNothing);
  });

  testWidgets('set detail keeps an evening service on the scheduled date', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SetDetailScreen(
          setList: setList(
            id: 4,
            name: 'Evening service',
            scheduledFor: DateTime.parse(
              '2026-12-06T20:00:00.000000Z',
            ).toLocal(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sun, Dec 6 · 8:00 PM'), findsOneWidget);
    expect(find.textContaining('Dec 7'), findsNothing);
  });

  testWidgets('a set notification opens the saved set and marks it read', (
    tester,
  ) async {
    final database = AppDatabase.memory();
    addTearDown(database.close);
    await SetLocalStore(database).replaceAll([
      setList(
        id: 1,
        name: 'December 6 Sunday (1st Mass)',
        scheduledFor: DateTime.parse('2026-12-06T06:30:00.000000Z'),
      ),
    ]);

    var markedRead = false;
    final link = AppLink();
    await tester.pumpWidget(
      AppLinkScope(
        link: link,
        child: MaterialApp(
          home: ScheduledScreen(
            repository: _repository(database),
            notificationApi: NotificationApi(
              client: MockClient((request) async {
                markedRead = request.method == 'POST';
                return http.Response(
                  jsonEncode({
                    'data': {'id': 7, 'read': true},
                  }),
                  200,
                );
              }),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    link.open(const PendingSetLink(setId: 1, notificationId: 7));
    await tester.pumpAndSettle();

    expect(markedRead, isTrue);
    expect(find.text('December 6 Sunday (1st Mass)'), findsWidgets);
    expect(find.text('Sun, Dec 6 · 6:30 AM'), findsOneWidget);
  });

  testWidgets('a missing set notification says it is no longer available', (
    tester,
  ) async {
    final database = AppDatabase.memory();
    addTearDown(database.close);
    final link = AppLink();

    await tester.pumpWidget(
      AppLinkScope(
        link: link,
        child: MaterialApp(
          home: ScheduledScreen(
            repository: _repository(database),
            notificationApi: QuietNotificationApi(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    link.open(const PendingSetLink(setId: 99, notificationId: 8));
    await tester.pumpAndSettle();

    expect(find.text('This set is no longer available.'), findsOneWidget);
  });

  testWidgets(
    'a set notification shows it is opening while the download runs',
    (tester) async {
      final database = AppDatabase.memory();
      addTearDown(database.close);
      final download = Completer<void>();
      final link = AppLink();

      await tester.pumpWidget(
        AppLinkScope(
          link: link,
          child: MaterialApp(
            home: ScheduledScreen(
              repository: SetRepository(
                api: SetApi(
                  client: MockClient((request) async {
                    await download.future;
                    return http.Response(
                      jsonEncode({
                        'data': [
                          {
                            'id': 1,
                            'name': 'December 6 Sunday (1st Mass)',
                            'scheduledFor': '2026-12-06T06:30:00.000000Z',
                            'createdByUserId': 1,
                            'notes': null,
                            'setSongs': [],
                            'createdAt': '2026-01-01T00:00:00.000000Z',
                            'updatedAt': '2026-01-02T00:00:00.000000Z',
                          },
                        ],
                      }),
                      200,
                    );
                  }),
                ),
                localStore: SetLocalStore(database),
                songApi: SongApi(
                  client: MockClient((request) async => http.Response('', 500)),
                ),
                songLocalStore: SongLocalStore(database),
              ),
              notificationApi: QuietNotificationApi(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

    link.open(const PendingSetLink(setId: 1, notificationId: 7));
    await tester.pump();
    await tester.pump();

    expect(find.text('Opening set list…'), findsOneWidget);

      download.complete();
      await tester.pumpAndSettle();

      expect(find.text('Opening set list…'), findsNothing);
      expect(find.text('December 6 Sunday (1st Mass)'), findsWidgets);
    },
  );
}

SetRepository _repository(AppDatabase database) {
  return SetRepository(
    api: SetApi(client: MockClient((request) async => http.Response('', 500))),
    localStore: SetLocalStore(database),
    songApi: SongApi(
      client: MockClient((request) async => http.Response('', 500)),
    ),
    songLocalStore: SongLocalStore(database),
  );
}
