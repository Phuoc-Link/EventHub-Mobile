import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/app.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/event_form_strings.dart';
import 'package:mobile/core/constants/explore_strings.dart';
import 'package:mobile/core/constants/my_events_strings.dart';
import 'package:mobile/core/constants/notification_strings.dart';
import 'package:mobile/core/constants/profile_strings.dart';
import 'package:mobile/core/constants/registration_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/event_summary.dart';
import 'package:mobile/features/events/data/models/my_event_summary.dart';
import 'package:mobile/features/notifications/data/notification_item.dart';
import 'package:mobile/features/notifications/data/notification_repository.dart';
import 'package:mobile/features/registrations/data/models/registered_event.dart';
import 'package:mobile/features/registrations/data/registration_repository.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements AuthRepository {}

class _EventRepository extends Mock implements EventRepository {}

class _RegistrationRepository extends Mock implements RegistrationRepository {}

class _Notifications extends Mock implements NotificationRepository {}

class _MemoryTokenStorage extends TokenStorage {
  _MemoryTokenStorage(this.value);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;

  @override
  Future<void> clear() async => value = null;
}

const _user = UserModel(
  id: 1,
  fullName: 'Nguyễn An',
  email: 'an@example.test',
  role: 'user',
);

Future<void> _openApp(
  WidgetTester tester,
  _Repository repository,
  _MemoryTokenStorage storage, {
  _EventRepository? eventRepository,
  _RegistrationRepository? registrations,
  _Notifications? notificationRepository,
  bool waitForData = true,
}) async {
  final events = eventRepository ?? _EventRepository();
  final notifications = notificationRepository ?? _Notifications();
  if (notificationRepository == null) {
    when(notifications.unreadCount).thenAnswer((_) async => 0);
  }
  if (eventRepository == null) {
    when(() => events.discover(page: 1, query: ''))
        .thenAnswer((_) async => _emptyPage<EventSummary>());
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig.fromBaseUrl('https://api.example.test'),
        ),
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(repository),
        eventRepositoryProvider.overrideWithValue(events),
        notificationRepositoryProvider.overrideWithValue(notifications),
        if (registrations != null)
          registrationRepositoryProvider.overrideWithValue(registrations),
      ],
      child: const EventHubApp(),
    ),
  );
  if (waitForData) await tester.pumpAndSettle();
}

PageResult<T> _emptyPage<T>() => PageResult(
  items: const [],
  currentPage: 1,
  perPage: 20,
  lastPage: 1,
  total: 0,
  next: null,
);

void main() {
  testWidgets('the top bell shows the unread count and opens notifications', (
    tester,
  ) async {
    final auth = _Repository();
    final notifications = _Notifications();
    when(auth.me).thenAnswer((_) async => _user);
    when(notifications.unreadCount).thenAnswer((_) async => 2);
    when(() => notifications.list(page: 1))
        .thenAnswer((_) async => _emptyPage<NotificationItem>());
    await _openApp(
      tester,
      auth,
      _MemoryTokenStorage('stored-test-session'),
      notificationRepository: notifications,
    );

    final bell = find.byTooltip(NotificationStrings.title);
    expect(find.descendant(of: bell, matching: find.text('2')), findsOneWidget);
    expect(
      tester.getCenter(bell).dx,
      lessThan(tester.getCenter(find.byTooltip(AppStrings.profile)).dx),
    );
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(AppBar, NotificationStrings.title),
      findsOneWidget,
    );
    verify(() => notifications.list(page: 1)).called(1);
  });

  testWidgets(
    'restores a session and logs out even when the server is offline',
    (tester) async {
      final repository = _Repository();
      final storage = _MemoryTokenStorage('stored-test-session');
      when(repository.me).thenAnswer((_) async => _user);
      when(repository.logout).thenThrow(const NetworkException());
      await _openApp(tester, repository, storage);

      expect(find.text(AppStrings.explore), findsOneWidget);
      final create = find.byTooltip(AppStrings.createEvent);
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(AppBar, AppStrings.createEvent),
        findsOneWidget,
      );
      final title = find.widgetWithText(TextFormField, EventFormStrings.title);
      await tester.ensureVisible(title);
      await tester.enterText(title, 'Sự kiện đang nhập');
      final context = tester.element(find.byType(AppBar));
      await tester.tap(
        find.byTooltip(MaterialLocalizations.of(context).backButtonTooltip),
      );
      await tester.pumpAndSettle();
      expect(find.text(EventFormStrings.discardedTitle), findsOneWidget);
      await tester.tap(find.text(EventFormStrings.discard));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.explore), findsOneWidget);

      await tester.tap(find.byTooltip(AppStrings.profile));
      await tester.pumpAndSettle();
      expect(find.text(_user.fullName), findsOneWidget);
      expect(find.text(_user.email), findsOneWidget);

      await tester.tap(find.text(AppStrings.logOut));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, AppStrings.logOut));
      await tester.pumpAndSettle();
      expect(storage.value, isNull);
      expect(find.text(AppStrings.explore), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(2));

      await tester.pumpWidget(const SizedBox.shrink());
      await _openApp(tester, repository, storage);
      expect(find.byType(TextFormField), findsNWidgets(2));
      verify(repository.me).called(1);
      verify(repository.logout).called(1);
    },
  );

  testWidgets(
    'expired token returns to login and reports the expired session',
    (tester) async {
      final repository = _Repository();
      final storage = _MemoryTokenStorage('expired-test-session');
      when(repository.me).thenThrow(
        const ApiException(
          httpStatus: 401,
          code: 'UNAUTHENTICATED',
          message: 'Vui lòng đăng nhập.',
        ),
      );
      await _openApp(tester, repository, storage);

      expect(storage.value, isNull);
      expect(find.text(AppStrings.sessionExpired), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
    },
  );

  testWidgets('splash keeps the token offline and retries validation', (
    tester,
  ) async {
    final repository = _Repository();
    final storage = _MemoryTokenStorage('stored-test-session');
    var attempts = 0;
    when(repository.me).thenAnswer((_) async {
      if (attempts++ == 0) throw const NetworkException();
      return _user;
    });
    await _openApp(tester, repository, storage);

    expect(storage.value, 'stored-test-session');
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
    await tester.tap(find.text(AppStrings.tryAgain));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.explore), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('list states and profile navigation fit a narrow dark screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final auth = _Repository();
    final events = _EventRepository();
    final registrations = _RegistrationRepository();
    final exploreReady = Completer<void>();
    final registeredReady = Completer<void>();
    final managedReady = Completer<void>();

    Future<PageResult<T>> load<T>(Completer<void> ready) async {
      if (ready.isCompleted) return _emptyPage<T>();
      await ready.future;
      throw const NetworkException();
    }

    when(auth.me).thenAnswer((_) async => _user);
    when(() => events.discover(page: 1, query: ''))
        .thenAnswer((_) => load<EventSummary>(exploreReady));
    when(() => events.myEvents(page: 1))
        .thenAnswer((_) => load<MyEventSummary>(managedReady));
    when(() => registrations.mine(page: 1))
        .thenAnswer((_) => load<RegisteredEvent>(registeredReady));
    await _openApp(
      tester,
      auth,
      _MemoryTokenStorage('stored-test-session'),
      eventRepository: events,
      registrations: registrations,
      waitForData: false,
    );

    for (final (tab, ready, loadingLabel, emptyTitle) in [
      (
        AppStrings.explore,
        exploreReady,
        ExploreStrings.loading,
        ExploreStrings.emptyTitle,
      ),
      (
        AppStrings.registered,
        registeredReady,
        RegistrationListStrings.loading,
        RegistrationListStrings.emptyTitle,
      ),
      (
        AppStrings.manage,
        managedReady,
        MyEventsStrings.loading,
        MyEventsStrings.emptyTitle,
      ),
    ]) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      if (tab != AppStrings.explore) {
        await tester.tap(find.text(tab));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is CircularProgressIndicator &&
              widget.semanticsLabel == loadingLabel,
        ),
        findsOneWidget,
      );
      ready.complete();
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.networkUnavailable), findsOneWidget);
      await tester.tap(find.text(AppStrings.tryAgain));
      await tester.pumpAndSettle();
      expect(find.text(emptyTitle), findsOneWidget);
    }

    await tester.tap(find.byTooltip(AppStrings.profile));
    await tester.pumpAndSettle();
    final edit = find.text(ProfileStrings.edit);
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    final appBar = find.widgetWithText(AppBar, ProfileStrings.edit);
    expect(appBar, findsOneWidget);
    expect(Theme.of(tester.element(appBar)).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });
}
