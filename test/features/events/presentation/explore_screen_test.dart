import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/explore_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/event_summary.dart';
import 'package:mobile/features/events/presentation/screens/explore_screen.dart';
import 'package:mobile/features/events/presentation/widgets/event_filter_sheet.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements EventRepository {}

const _event = EventSummary(
  id: 12,
  title: 'Hội thảo EventHub',
  status: EventStatus.open,
  createdAt: '02-12-2026 08:00:00',
  representativeSchedule: RepresentativeSchedule(
    id: 42,
    date: '05-12-2026',
    startTime: '09:00:00',
    endTime: '10:30:00',
    location: 'Hội trường A',
  ),
);

const _anotherEvent = EventSummary(
  id: 13,
  title: 'Gặp gỡ Cộng đồng',
  status: EventStatus.open,
  createdAt: '02-12-2026 09:00:00',
  representativeSchedule: RepresentativeSchedule(
    id: 43,
    date: '06-12-2026',
    startTime: '10:00:00',
    endTime: '11:30:00',
    location: 'Hội trường B',
  ),
);

PageResult<EventSummary> _page(
  List<EventSummary> items, {
  int currentPage = 1,
  bool hasNext = false,
}) => PageResult(
  items: items,
  currentPage: currentPage,
  perPage: 1,
  lastPage: currentPage == 2 || hasNext ? 2 : 1,
  total: currentPage == 2 || hasNext ? 2 : items.length,
  next: hasNext ? 'https://example.test/api/v1/events?page=2' : null,
);

Future<void> _openExplore(WidgetTester tester, _Repository repository) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    initialLocation: '/explore',
    routes: [
      GoRoute(
        path: '/explore',
        builder: (_, _) => const Scaffold(body: ExploreScreen()),
      ),
      GoRoute(
        path: '/events/:id',
        builder: (_, state) => Text(state.uri.toString()),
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
  setUpAll(() async {
    await initializeDateFormatting('vi');
    registerFallbackValue(EventStatus.open);
  });

  testWidgets('debounces search and opens detail on the representative day', (
    tester,
  ) async {
    final repository = _Repository();
    final queries = <String?>[];
    when(() => repository.discover(page: 1, query: any(named: 'query')))
        .thenAnswer((invocation) async {
          queries.add(invocation.namedArguments[#query] as String?);
          return _page([_event]);
        });
    await _openExplore(tester, repository);
    expect(queries, ['']);
    expect(find.text('05/12/2026 · 09:00–10:30'), findsOneWidget);

    final search = find.byType(TextField);
    await tester.enterText(search, 'hội');
    await tester.pump(const Duration(milliseconds: 399));
    expect(queries, ['']);
    await tester.enterText(search, 'hội thảo');
    await tester.pump(const Duration(milliseconds: 399));
    expect(queries, ['']);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(queries, ['', 'hội thảo']);

    await tester.tap(find.text(_event.title));
    await tester.pumpAndSettle();
    expect(find.text('/events/12?schedule=42'), findsOneWidget);
  });

  testWidgets('advanced status clears quick selection and can be reset', (
    tester,
  ) async {
    final repository = _Repository();
    final requests = <({String? query, EventStatus? status})>[];
    when(
      () => repository.discover(
        page: 1,
        query: any(named: 'query'),
        status: any(named: 'status'),
      ),
    ).thenAnswer((invocation) async {
      requests.add((
        query: invocation.namedArguments[#query] as String?,
        status: invocation.namedArguments[#status] as EventStatus?,
      ));
      return _page([_event]);
    });
    await _openExplore(tester, repository);
    await tester.enterText(find.byType(TextField), 'EventHub');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(ExploreStrings.filters));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(EventStatus.cancelled.label).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(ExploreStrings.applyFilters));
    await tester.pumpAndSettle();
    expect(requests.last, (query: 'EventHub', status: EventStatus.cancelled));
    expect(
      tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .every((chip) => !chip.selected),
      isTrue,
    );

    await tester.tap(find.text(ExploreStrings.clearFilters));
    await tester.pumpAndSettle();
    expect(requests.last, (query: 'EventHub', status: null));
    final upcoming = find.ancestor(
      of: find.text(ExploreStrings.upcoming),
      matching: find.byType(ChoiceChip),
    );
    expect(tester.widget<ChoiceChip>(upcoming).selected, isTrue);
  });

  testWidgets('filter sheet disables applying an invalid date range', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: EventFilterSheet(
            initialStartDate: DateTime.utc(2026, 12, 6),
            initialEndDate: DateTime.utc(2026, 12, 5),
          ),
        ),
      ),
    );
    final apply = find.widgetWithText(
      FilledButton,
      ExploreStrings.applyFilters,
    );
    expect(find.text(ExploreStrings.invalidDateRange), findsOneWidget);
    expect(tester.widget<FilledButton>(apply).onPressed, isNull);
    await tester.tap(find.byTooltip(ExploreStrings.clearEndDate));
    await tester.pumpAndSettle();
    expect(find.text(ExploreStrings.invalidDateRange), findsNothing);
    expect(tester.widget<FilledButton>(apply).onPressed, isNotNull);
  });

  testWidgets('a next-page error keeps the first page and waits for retry', (
    tester,
  ) async {
    final repository = _Repository();
    var attempts = 0;
    when(() => repository.discover(page: 1, query: ''))
        .thenAnswer((_) async => _page([_event], hasNext: true));
    when(() => repository.discover(page: 2, query: '')).thenAnswer((_) async {
      if (++attempts == 1) throw const NetworkException();
      return _page([_anotherEvent], currentPage: 2);
    });
    await _openExplore(tester, repository);
    expect(find.text(_event.title), findsOneWidget);
    expect(attempts, 1);
    expect(find.text(AppStrings.networkUnavailable), findsOneWidget);

    await tester.tap(find.text(AppStrings.tryAgain));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text(_event.title), findsOneWidget);
    expect(find.text(_anotherEvent.title), findsOneWidget);
    expect(find.text(AppStrings.networkUnavailable), findsNothing);
  });
}
