import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:edu_insight/core/network/api_client.dart';
import 'package:edu_insight/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:edu_insight/features/student/data/models/student_models.dart';
import 'package:edu_insight/features/student/data/repositories/student_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fake backend for `/me/notifications*` that records every request.
class _NotificationsBackend implements HttpClientAdapter {
  bool failList = false;
  bool failDelete = false;
  final requests = <String>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add('${options.method} ${options.path}');
    ResponseBody json(Object? body, [int status = 200]) =>
        ResponseBody.fromString(jsonEncode(body), status, headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });

    if (options.method == 'GET' && options.path == '/me/notifications') {
      if (failList) {
        return json({'message': 'Server exploded'}, 500);
      }
      final now = DateTime.now();
      return json({
        'content': [
          {
            'id': 'n1',
            'title': 'Results published',
            'body': 'Your semester results are now available.',
            'category': 'ACADEMIC',
            'isRead': false,
            'createdAt': now.toIso8601String(),
          },
          {
            'id': 'n2',
            'title': 'Study plan ready',
            'body': 'Your AI study plan was updated.',
            'type': 'AI_STUDY_PLAN',
            'read': false,
            'createdAt': now.toIso8601String(),
          },
          {
            'id': 'n3',
            'title': 'New sign-in',
            'body': 'We noticed a new sign-in.',
            'category': 'SECURITY',
            'readAt': '2026-01-01T00:00:00Z',
            'createdAt': now.subtract(const Duration(days: 3)).toIso8601String(),
          },
        ],
      });
    }
    if (options.path == '/me/notifications/unread-count') {
      // Shape the live backend returns.
      return json({'unread': 11});
    }
    if (options.method == 'DELETE' && failDelete) {
      return json({'message': 'Could not delete'}, 500);
    }
    return json({});
  }
}

void main() {
  late HttpClientAdapter originalAdapter;
  late _NotificationsBackend backend;
  late List<int> unreadEvents;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    originalAdapter = ApiClient.instance.dio.httpClientAdapter;
    backend = _NotificationsBackend();
    ApiClient.instance.dio.httpClientAdapter = backend;
    unreadEvents = [];
  });

  tearDown(() {
    ApiClient.instance.dio.httpClientAdapter = originalAdapter;
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: NotificationsScreen(onUnreadCountChanged: unreadEvents.add),
    ));
    await tester.pumpAndSettle();
  }

  // Let in-flight Dio requests finish (they use timers the frame loop
  // does not wait for once animations have stopped).
  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Finder chip(String label) => find.ancestor(
        of: find.text(label),
        matching: find.byType(GestureDetector),
      );

  testWidgets('loads list, groups Today/Earlier, reports unread count',
      (tester) async {
    await pumpScreen(tester);

    expect(backend.requests, contains('GET /me/notifications'));
    expect(find.text('Results published'), findsOneWidget);
    expect(find.text('Study plan ready'), findsOneWidget);
    expect(find.text('New sign-in'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    expect(unreadEvents.last, 2);
  });

  testWidgets('category filter chips filter the list', (tester) async {
    await pumpScreen(tester);

    await tester.tap(chip('AI').first);
    await tester.pumpAndSettle();
    expect(find.text('Study plan ready'), findsOneWidget);
    expect(find.text('Results published'), findsNothing);

    // The System chip sits off-screen at phone width; scroll the chip row.
    await tester.dragUntilVisible(
      find.text('System'),
      find.byType(ListView).at(1),
      const Offset(-100, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(chip('System').first);
    await tester.pumpAndSettle();
    expect(find.text('New sign-in'), findsOneWidget);
    expect(find.text('Study plan ready'), findsNothing);
  });

  testWidgets('tapping a card marks it read and opens its detail sheet',
      (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Results published'));
    await tester.pumpAndSettle();
    expect(backend.requests, contains('POST /me/notifications/n1/read'));
    expect(unreadEvents.last, 1);
    expect(find.text('Close'), findsOneWidget);
    expect(find.text('View exam results'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Close'), findsNothing);

    // Tapping an already-read item opens details without calling the API again.
    backend.requests.clear();
    await tester.tap(find.text('Results published'));
    await tester.pumpAndSettle();
    expect(backend.requests, isEmpty);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('Mark all read calls read-all and clears unread', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(backend.requests, contains('POST /me/notifications/read-all'));
    expect(unreadEvents.last, 0);

    // Button is disabled once nothing is unread.
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Mark all read'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('swipe to delete calls DELETE and removes item', (tester) async {
    await pumpScreen(tester);

    await tester.drag(find.text('Results published'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await flush(tester);
    expect(backend.requests, contains('DELETE /me/notifications/n1'));
    expect(find.text('Results published'), findsNothing);
    expect(unreadEvents.last, 1);
  });

  testWidgets('failed delete restores the item and shows an error',
      (tester) async {
    backend.failDelete = true;
    await pumpScreen(tester);

    await tester.drag(find.text('Results published'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await flush(tester);
    expect(backend.requests, contains('DELETE /me/notifications/n1'));
    expect(find.text('Results published'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('load error shows Retry, and Retry reloads', (tester) async {
    backend.failList = true;
    await pumpScreen(tester);
    expect(find.text('Retry'), findsOneWidget);

    backend.failList = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Results published'), findsOneWidget);
  });

  group('AppNotification.fromJson category mapping', () {
    String cat(String raw) =>
        AppNotification.fromJson({'id': 'x', 'category': raw}).category;

    test('maps obvious categories', () {
      expect(cat('ACADEMIC'), 'Academic');
      expect(cat('AI_RISK_ALERT'), 'AI');
      expect(cat('SECURITY'), 'System');
    });

    // These probe the substring matching on "AI".
    test('does not treat words that merely contain "AI" as AI', () {
      expect(cat('SYSTEM_MAINTENANCE'), isNot('AI')); // mAIntenance
      expect(cat('GRADE_AVAILABLE'), isNot('AI')); // avAIlable
      expect(cat('EMAIL_VERIFIED'), isNot('AI')); // emAIl
    });
  });

  test('createdAt from the server (UTC) is shown in local time', () {
    final n = AppNotification.fromJson({
      'id': 'x',
      'createdAt': '2026-12-18T16:20:21Z',
    });
    final utc = DateTime.utc(2026, 12, 18, 16, 20, 21);
    expect(n.createdAt!.isUtc, isFalse);
    expect(n.createdAt, utc.toLocal());
  });

  group('unread count', () {
    test('parses the shapes the backend may return', () {
      expect(StudentRepository.parseUnreadCount({'unread': 11}), 11);
      expect(StudentRepository.parseUnreadCount({'unreadCount': 4}), 4);
      expect(StudentRepository.parseUnreadCount({'count': '3'}), 3);
      expect(StudentRepository.parseUnreadCount({'data': {'unread': 2}}), 2);
      expect(StudentRepository.parseUnreadCount({'data': 5}), 5);
      expect(StudentRepository.parseUnreadCount(7), 7);
      expect(StudentRepository.parseUnreadCount(null), 0);
      expect(StudentRepository.parseUnreadCount(<String, dynamic>{}), 0);
    });

    test('getUnreadCount reads {"unread": 11} from the API', () async {
      expect(await StudentRepository().getUnreadCount(), 11);
      expect(backend.requests, ['GET /me/notifications/unread-count']);
    });
  });
}
