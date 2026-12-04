import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/constants/notification_strings.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/notifications/data/notification_item.dart';
import 'package:mobile/features/notifications/data/notification_repository.dart';
import 'package:mobile/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements NotificationRepository {}

class _SignedIn extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
    UserModel(id: 1, fullName: 'An', email: 'an@example.test', role: 'user'),
  );
}

final _createdAt = DateTime.utc(2026, 12, 5, 3, 30);

NotificationItem _notice({
  required NotificationType type,
  required String message,
  int id = 1,
  int? eventId,
  int? scheduleId,
  DateTime? readAt,
}) => NotificationItem(
  id: id,
  type: type,
  message: message,
  createdAt: _createdAt,
  eventId: eventId,
  scheduleId: scheduleId,
  readAt: readAt,
);

PageResult<NotificationItem> _page(
  List<NotificationItem> rows, {
  int page = 1,
  String? next,
}) => PageResult(
  items: rows,
  currentPage: page,
  perPage: 20,
  lastPage: next == null ? page : page + 1,
  total: next == null ? rows.length : 21,
  next: next,
);

Future<void> _openNotifications(
  WidgetTester tester,
  _Repository repository,
) async {
  tester.view.physicalSize = const Size(320, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = GoRouter(
    initialLocation: '/notifications',
    routes: [
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/events/:eventId',
        builder: (_, state) => Scaffold(body: Text(state.uri.toString())),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_SignedIn.new),
        notificationRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('vi'));

  testWidgets(
    'cancelled event stays visible without a tap and can be read in bulk',
    (tester) async {
      final repository = _Repository();
      const message = 'Hội thảo EventHub đã bị hủy.';
      var read = false;
      when(repository.unreadCount).thenAnswer((_) async => read ? 0 : 1);
      when(() => repository.list(page: 1)).thenAnswer(
        (_) async => _page([
          _notice(
            type: NotificationType.eventCancelled,
            message: message,
            eventId: 12,
            scheduleId: 41,
            readAt: read ? _createdAt : null,
          ),
        ]),
      );
      when(repository.markAllRead).thenAnswer((_) async {
        read = true;
        return 0;
      });
      await _openNotifications(tester, repository);

      expect(find.text('05/12/2026 10:30'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
      await tester.tap(find.text(message));
      await tester.pumpAndSettle();
      verifyNever(() => repository.markRead(any()));
      expect(find.text(NotificationStrings.title), findsOneWidget);

      await tester.tap(find.text(NotificationStrings.readAll));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, NotificationStrings.readAll),
            )
            .onPressed,
        isNull,
      );
      verify(repository.markAllRead).called(1);
      verify(repository.unreadCount).called(2);
    },
  );

  testWidgets('marks a registration read and opens its matching schedule', (
    tester,
  ) async {
    final repository = _Repository();
    const message = 'An đã đăng ký Hội thảo EventHub.';
    final unread = _notice(
      type: NotificationType.scheduleRegistered,
      message: message,
      eventId: 12,
      scheduleId: 41,
    );
    final read = _notice(
      type: NotificationType.scheduleRegistered,
      message: message,
      eventId: 12,
      scheduleId: 41,
      readAt: _createdAt,
    );
    var current = unread;
    when(repository.unreadCount)
        .thenAnswer((_) async => current.isUnread ? 1 : 0);
    when(() => repository.list(page: 1))
        .thenAnswer((_) async => _page([current]));
    when(() => repository.markRead(unread.id))
        .thenAnswer((_) async => current = read);
    await _openNotifications(tester, repository);

    await tester.tap(find.text(message));
    await tester.pumpAndSettle();

    verify(() => repository.markRead(unread.id)).called(1);
    expect(find.text('/events/12?schedule=41'), findsOneWidget);
  });

  testWidgets('stays in the list if a schedule was deleted before the tap', (
    tester,
  ) async {
    final repository = _Repository();
    const message = 'Buổi đã thay đổi giờ bắt đầu.';
    final unread = _notice(
      type: NotificationType.scheduleUpdated,
      message: message,
      eventId: 12,
      scheduleId: 41,
    );
    final unlinked = _notice(
      type: NotificationType.scheduleUpdated,
      message: message,
      readAt: _createdAt,
    );
    var current = unread;
    when(repository.unreadCount)
        .thenAnswer((_) async => current.isUnread ? 1 : 0);
    when(() => repository.list(page: 1))
        .thenAnswer((_) async => _page([current]));
    when(() => repository.markRead(unread.id))
        .thenAnswer((_) async => current = unlinked);
    await _openNotifications(tester, repository);

    await tester.tap(find.text(message));
    await tester.pumpAndSettle();

    expect(find.text(NotificationStrings.title), findsOneWidget);
    expect(find.text(NotificationStrings.targetMissing), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('loads the next page using its page number', (tester) async {
    final repository = _Repository();
    final first = _notice(
      type: NotificationType.eventCancelled,
      message: 'Mới hơn',
    );
    final second = _notice(
      type: NotificationType.eventCancelled,
      message: 'Cũ hơn',
      id: 2,
    );
    when(repository.unreadCount).thenAnswer((_) async => 2);
    when(() => repository.list(page: 1)).thenAnswer(
      (_) async => _page([
        first,
      ], next: 'https://example.test/api/v1/notifications?page=2'),
    );
    when(() => repository.list(page: 2))
        .thenAnswer((_) async => _page([second], page: 2));
    await _openNotifications(tester, repository);

    expect(find.text(second.message), findsNothing);
    await tester.tap(find.text(NotificationStrings.loadMore));
    await tester.pumpAndSettle();

    expect(find.text(first.message), findsOneWidget);
    expect(find.text(second.message), findsOneWidget);
    expect(find.text(NotificationStrings.loadMore), findsNothing);
    verify(() => repository.list(page: 2)).called(1);
  });
}
