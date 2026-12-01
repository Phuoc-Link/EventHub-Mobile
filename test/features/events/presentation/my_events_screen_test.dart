import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/my_events_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/my_event_summary.dart';
import 'package:mobile/features/events/data/models/schedule_model.dart';
import 'package:mobile/features/events/presentation/screens/my_events_screen.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements EventRepository {}

const _event = MyEventSummary(
  id: 12,
  title: 'Hội thảo EventHub',
  status: EventStatus.open,
  createdAt: '02-12-2026 08:00:00',
  schedules: [
    ScheduleModel(
      id: 41,
      date: '05-12-2026',
      startTime: '09:00:00',
      endTime: '10:30:00',
      location: 'Hội trường A',
      capacity: 30,
      registeredCount: 0,
      remainingSlots: 30,
      status: ScheduleStatus.open,
      canRegister: false,
      canCancelRegistration: false,
    ),
    ScheduleModel(
      id: 42,
      date: '06-12-2026',
      startTime: '10:00:00',
      endTime: '11:30:00',
      location: 'Hội trường B',
      capacity: 30,
      registeredCount: 0,
      remainingSlots: 30,
      status: ScheduleStatus.open,
      canRegister: false,
      canCancelRegistration: false,
    ),
  ],
  canEdit: true,
  canCancelEvent: true,
  canDelete: false,
);

const _cancelledEvent = MyEventSummary(
  id: 13,
  title: 'Hội thảo đã hủy',
  status: EventStatus.cancelled,
  createdAt: '01-12-2026 08:00:00',
  cancelledAt: '02-12-2026 08:00:00',
  schedules: [_cancelledSchedule],
  canEdit: false,
  canCancelEvent: false,
  canDelete: true,
);

const _cancelledSchedule = ScheduleModel(
  id: 43,
  date: '07-12-2026',
  startTime: '09:00:00',
  endTime: '10:30:00',
  location: 'Hội trường C',
  capacity: 10,
  registeredCount: 0,
  remainingSlots: 10,
  status: ScheduleStatus.open,
  canRegister: false,
  canCancelRegistration: false,
);

PageResult<MyEventSummary> _page(
  List<MyEventSummary> items, {
  int currentPage = 1,
  bool hasNext = false,
}) => PageResult(
  items: items,
  currentPage: currentPage,
  perPage: 1,
  lastPage: currentPage == 2 || hasNext ? 2 : 1,
  total: currentPage == 2 || hasNext ? 2 : items.length,
  next: hasNext ? 'https://example.test/api/v1/me/events?page=2' : null,
);

Future<void> _openMyEvents(WidgetTester tester, _Repository repository) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = GoRouter(
    initialLocation: '/manage',
    routes: [
      GoRoute(
        path: '/manage',
        builder: (_, _) => const Scaffold(body: MyEventsScreen()),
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
      overrides: [eventRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('vi'));

  testWidgets('shows every schedule and opens the event detail', (
    tester,
  ) async {
    final repository = _Repository();
    when(() => repository.myEvents(page: 1))
        .thenAnswer((_) async => _page([_event]));
    await _openMyEvents(tester, repository);

    expect(find.text(AppStrings.manageEvents), findsOneWidget);
    expect(find.text('05/12/2026 · 09:00–10:30'), findsOneWidget);
    expect(find.text('06/12/2026 · 10:00–11:30'), findsOneWidget);
    await tester.tap(find.text(_event.title));
    await tester.pumpAndSettle();
    expect(find.text('/events/12'), findsOneWidget);
  });

  testWidgets('keeps the first page visible when the next page fails', (
    tester,
  ) async {
    final repository = _Repository();
    var attempts = 0;
    when(() => repository.myEvents(page: 1))
        .thenAnswer((_) async => _page([_event], hasNext: true));
    when(() => repository.myEvents(page: 2)).thenAnswer((_) async {
      if (++attempts == 1) throw const NetworkException();
      return _page([_cancelledEvent], currentPage: 2);
    });
    await _openMyEvents(tester, repository);

    expect(attempts, 1);
    expect(find.text(_event.title), findsOneWidget);
    expect(find.text(AppStrings.networkUnavailable), findsOneWidget);
    await tester.tap(find.text(AppStrings.tryAgain));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text(_event.title), findsOneWidget);
    expect(find.text(_cancelledEvent.title), findsOneWidget);
    expect(find.text(EventStatus.cancelled.label), findsOneWidget);
    expect(find.text(AppStrings.networkUnavailable), findsNothing);
  });

  testWidgets('shows how to create the first event when the list is empty', (
    tester,
  ) async {
    final repository = _Repository();
    when(() => repository.myEvents(page: 1)).thenAnswer((_) async => _page([]));
    await _openMyEvents(tester, repository);

    expect(find.text(MyEventsStrings.emptyTitle), findsOneWidget);
    expect(find.text(MyEventsStrings.emptyHint), findsOneWidget);
  });
}
