import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/registration_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/events/data/models/schedule_model.dart';
import 'package:mobile/features/events/presentation/widgets/event_card.dart';
import 'package:mobile/features/registrations/data/models/registered_event.dart';
import 'package:mobile/features/registrations/data/models/registration_model.dart';
import 'package:mobile/features/registrations/data/registration_repository.dart';
import 'package:mobile/features/registrations/presentation/screens/my_registrations_screen.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements RegistrationRepository {}

const _registeredAt = '20-11-2026 08:00:00';

ScheduleModel _registeredSchedule(int id, String date, ScheduleStatus status) {
  return ScheduleModel(
    id: id,
    date: date,
    startTime: '09:00:00',
    endTime: '11:00:00',
    location: 'Hội trường A',
    capacity: 20,
    registeredCount: 1,
    remainingSlots: 19,
    status: status,
    myRegistration: RegistrationModel(
      id: id,
      scheduleId: id,
      status: RegistrationStatus.active,
      registeredAt: _registeredAt,
    ),
    canRegister: false,
    canCancelRegistration: false,
  );
}

RegisteredEvent _event(
  int id,
  String title, {
  EventStatus status = EventStatus.open,
  required List<ScheduleModel> schedules,
}) => RegisteredEvent(
  id: id,
  title: title,
  status: status,
  createdAt: _registeredAt,
  cancelledAt: status == EventStatus.cancelled ? '28-11-2026 12:00:00' : null,
  schedules: schedules,
);

PageResult<RegisteredEvent> _page(
  List<RegisteredEvent> events, {
  int page = 1,
  bool hasNext = false,
}) => PageResult(
  items: events,
  currentPage: page,
  perPage: 1,
  lastPage: hasNext || page == 2 ? 2 : 1,
  total: hasNext || page == 2 ? 2 : events.length,
  next: hasNext ? 'https://example.test/api/v1/me/registrations?page=2' : null,
);

Future<void> _openTab(WidgetTester tester, _Repository repository) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = GoRouter(
    initialLocation: '/registrations',
    routes: [
      GoRoute(
        path: '/registrations',
        builder: (_, _) => const Scaffold(body: MyRegistrationsScreen()),
      ),
      GoRoute(
        path: '/explore',
        builder: (_, _) => const Scaffold(body: Text(AppStrings.explore)),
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
      overrides: [registrationRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('vi'));

  testWidgets('an empty list opens the Explore tab from its only action', (
    tester,
  ) async {
    final repository = _Repository();
    when(() => repository.mine(page: 1)).thenAnswer((_) async => _page([]));
    await _openTab(tester, repository);

    expect(find.text(RegistrationListStrings.emptyTitle), findsOneWidget);
    expect(find.byType(EventCard), findsNothing);
    await tester.tap(find.text(RegistrationListStrings.explore));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.explore), findsOneWidget);
    verify(() => repository.mine(page: 1)).called(1);
  });

  testWidgets('one cancelled event card keeps both registered dates', (
    tester,
  ) async {
    final repository = _Repository();
    final event = _event(
      12,
      'Chuỗi hội thảo',
      status: EventStatus.cancelled,
      schedules: [
        _registeredSchedule(42, '25-11-2026', ScheduleStatus.ended),
        _registeredSchedule(43, '05-12-2026', ScheduleStatus.open),
      ],
    );
    when(() => repository.mine(page: 1))
        .thenAnswer((_) async => _page([event]));
    await _openTab(tester, repository);

    expect(find.byType(EventCard), findsOneWidget);
    expect(find.text(event.title), findsOneWidget);
    expect(find.text(EventStatus.cancelled.label), findsOneWidget);
    expect(find.text('25/11/2026 · 09:00–11:00'), findsOneWidget);
    expect(find.text('05/12/2026 · 09:00–11:00'), findsOneWidget);

    await tester.tap(find.text(event.title));
    await tester.pumpAndSettle();
    expect(find.text('/events/12?schedule=42'), findsOneWidget);
  });

  testWidgets('keeps the first page and retries a failed second page', (
    tester,
  ) async {
    final repository = _Repository();
    final first = _event(
      12,
      'Hội thảo hôm nay',
      schedules: [_registeredSchedule(42, '01-12-2026', ScheduleStatus.open)],
    );
    final second = _event(
      13,
      'Hội thảo hôm sau',
      schedules: [_registeredSchedule(43, '02-12-2026', ScheduleStatus.open)],
    );
    var attempts = 0;
    when(() => repository.mine(page: 1))
        .thenAnswer((_) async => _page([first], hasNext: true));
    when(() => repository.mine(page: 2)).thenAnswer((_) async {
      if (++attempts == 1) throw const NetworkException();
      return _page([second], page: 2);
    });
    await _openTab(tester, repository);

    expect(attempts, 1);
    expect(find.text(first.title), findsOneWidget);
    expect(find.text(AppStrings.networkUnavailable), findsOneWidget);
    await tester.tap(find.text(AppStrings.tryAgain));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text(first.title), findsOneWidget);
    expect(find.text(second.title), findsOneWidget);
    expect(find.text(AppStrings.networkUnavailable), findsNothing);
    verify(() => repository.mine(page: 1)).called(1);
    verify(() => repository.mine(page: 2)).called(2);
  });
}
