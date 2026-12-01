import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/event_form_field_strings.dart';
import 'package:mobile/core/constants/event_form_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/create_event_input.dart';
import 'package:mobile/features/events/data/models/creator_model.dart';
import 'package:mobile/features/events/data/models/event_detail.dart';
import 'package:mobile/features/events/data/models/event_summary.dart';
import 'package:mobile/features/events/data/models/my_event_summary.dart';
import 'package:mobile/features/events/data/models/schedule_model.dart';
import 'package:mobile/features/events/presentation/providers/explore_provider.dart';
import 'package:mobile/features/events/presentation/providers/my_events_provider.dart';
import 'package:mobile/features/events/presentation/screens/event_form_screen.dart';
import 'package:mobile/features/events/presentation/screens/my_events_screen.dart';
import 'package:mobile/features/events/presentation/widgets/schedule_form_tile.dart';
import 'package:mocktail/mocktail.dart';

class _Events extends Mock implements EventRepository {}

class _SignedIn extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
    UserModel(id: 1, fullName: 'An', email: 'an@example.test', role: 'user'),
  );
}

const _title = 'Hội thảo EventHub';
const _timestamp = '05-12-2026 01:00:00';

PageResult<T> _page<T>([List<T> items = const []]) => PageResult(
  items: items,
  currentPage: 1,
  perPage: 20,
  lastPage: 1,
  total: items.length,
  next: null,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi');
    registerFallbackValue(
      const CreateEventInput(title: '', description: '', schedules: []),
    );
  });

  testWidgets('server 422 targets the capacity field of the first schedule', (
    tester,
  ) async {
    final events = _Events();
    const capacityError = 'Sức chứa này không hợp lệ.';
    when(() => events.create(any())).thenThrow(
      const ApiException(
        httpStatus: 422,
        code: 'VALIDATION_FAILED',
        message: 'Dữ liệu không hợp lệ.',
        fieldErrors: {
          'schedules.0.capacity': [capacityError],
        },
      ),
    );
    await _openForm(tester, events);
    await _fillForm(tester, twoDays: true);
    await _submit(tester);
    await tester.pumpAndSettle();

    final fields = find.byWidgetPredicate(
      (widget) =>
          widget is InputDecorator &&
          widget.decoration.labelText == EventFormFieldStrings.capacity,
    );
    expect(
      tester.widget<InputDecorator>(fields.first).decoration.errorText,
      capacityError,
    );
    expect(
      tester.widget<InputDecorator>(fields.last).decoration.errorText,
      isNull,
    );
    verify(() => events.create(any())).called(1);
  });

  testWidgets('creates two days with a cover and refreshes both lists', (
    tester,
  ) async {
    final events = _Events();
    final schedules = ['05-12-2026', '06-12-2026'].indexed
        .map(
          (item) => ScheduleModel(
            id: item.$1 + 1,
            date: item.$2,
            startTime: '09:00:00',
            endTime: '11:00:00',
            location: 'Phòng A',
            capacity: 30,
            registeredCount: 0,
            remainingSlots: 30,
            status: ScheduleStatus.open,
            canRegister: false,
            canCancelRegistration: false,
          ),
        )
        .toList();
    final cover = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
    );
    var created = false;
    when(() => events.create(any())).thenAnswer((_) async {
      created = true;
      return EventDetail(
        id: 1,
        title: _title,
        status: EventStatus.open,
        createdAt: _timestamp,
        description: 'Giới thiệu ứng dụng.',
        creator: const CreatorModel(
          id: 1,
          fullName: 'An',
          email: 'an@example.test',
        ),
        version: 1,
        updatedAt: _timestamp,
        schedules: schedules,
        canEdit: true,
        canCancelEvent: true,
        canDelete: false,
      );
    });
    when(() => events.myEvents(page: 1)).thenAnswer(
      (_) async => _page<MyEventSummary>([
        if (created)
          MyEventSummary(
            id: 1,
            title: _title,
            status: EventStatus.open,
            createdAt: _timestamp,
            schedules: schedules,
            canEdit: true,
            canCancelEvent: true,
            canDelete: false,
          ),
      ]),
    );
    when(() => events.discover(page: 1, query: '')).thenAnswer(
      (_) async => _page<EventSummary>([
        if (created)
          const EventSummary(
            id: 1,
            title: _title,
            status: EventStatus.open,
            createdAt: _timestamp,
            representativeSchedule: RepresentativeSchedule(
              id: 1,
              date: '05-12-2026',
              startTime: '09:00:00',
              endTime: '11:00:00',
              location: 'Phòng A',
            ),
          ),
      ]),
    );
    final container = await _openForm(
      tester,
      events,
      pickCover: () async => XFile.fromData(cover, name: 'cover.png'),
    );
    final explore = container.listen(exploreProvider, (_, _) {});
    final owned = container.listen(myEventsProvider, (_, _) {});
    addTearDown(explore.close);
    addTearDown(owned.close);
    await tester.pumpAndSettle();
    await tester.tap(find.text(EventFormFieldStrings.chooseCover));
    await tester.pumpAndSettle();
    await _fillForm(tester, twoDays: true);
    await _submit(tester);
    await tester.pumpAndSettle();

    final input =
        verify(() => events.create(captureAny())).captured.single
            as CreateEventInput;
    expect(input.cover?.bytes, cover);
    expect(input.cover?.mimeType, 'image/png');
    expect(input.schedules.map((item) => item.date), [
      '05-12-2026',
      '06-12-2026',
    ]);
    expect(
      input.schedules.map((item) => item.startTime),
      everyElement('09:00:00'),
    );
    expect(input.schedules.map((item) => item.capacity), everyElement(30));
    expect(find.byType(MyEventsScreen), findsOneWidget);
    expect(find.text(_title), findsOneWidget);
    expect(container.read(exploreProvider).items.single.title, _title);
    verify(() => events.discover(page: 1, query: '')).called(2);
    verify(() => events.myEvents(page: 1)).called(2);
  });

  testWidgets('unknown create result keeps the form without retrying', (
    tester,
  ) async {
    final events = _Events();
    final pending = Completer<EventDetail>();
    when(() => events.myEvents(page: 1)).thenAnswer((_) async => _page());
    when(() => events.create(any())).thenAnswer((_) => pending.future);
    await _openForm(tester, events);
    await _fillForm(tester);
    await _submit(tester);
    await tester.pump();

    final disabled = find.descendant(
      of: find.byType(EventFormScreen),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(disabled).onPressed, isNull);
    pending.completeError(const NetworkException());
    await tester.pumpAndSettle();
    expect(find.text(EventFormStrings.uncertainTitle), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(EventFormStrings.uncertainTitle), findsOneWidget);
    await tester.tap(find.text(EventFormStrings.checkMyEvents));
    await tester.pumpAndSettle();
    expect(find.byType(MyEventsScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_title), findsOneWidget);
    expect(find.text('05/12/2026'), findsOneWidget);
    verify(() => events.create(any())).called(1);
    verify(() => events.myEvents(page: 1)).called(1);
  });

  testWidgets('today is selectable but a started time is rejected', (
    tester,
  ) async {
    final events = _Events();
    await _openForm(tester, events);
    await _fillForm(tester, startHour: '00');
    await _submit(tester);
    await tester.pumpAndSettle();

    expect(find.text(EventFormStrings.startInPast), findsOneWidget);
    verifyNever(() => events.create(any()));
  });
}

Future<ProviderContainer> _openForm(
  WidgetTester tester,
  _Events events, {
  Future<XFile?> Function()? pickCover,
}) async {
  final container = ProviderContainer.test(
    overrides: [
      eventRepositoryProvider.overrideWithValue(events),
      authProvider.overrideWith(_SignedIn.new),
    ],
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => EventFormScreen(
          now: () => DateTime.utc(2026, 12, 4, 18),
          pickCover: pickCover,
        ),
      ),
      GoRoute(
        path: '/manage',
        builder: (_, _) => const Scaffold(body: MyEventsScreen()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _fillForm(
  WidgetTester tester, {
  bool twoDays = false,
  String startHour = '09',
}) async {
  final title = find.widgetWithText(TextFormField, EventFormStrings.title);
  await tester.ensureVisible(title);
  await tester.enterText(title, _title);
  await tester.enterText(
    find.widgetWithText(TextFormField, EventFormStrings.description),
    'Giới thiệu ứng dụng.',
  );
  if (twoDays) {
    final addDay = find.text(EventFormStrings.addDate);
    await tester.ensureVisible(addDay);
    await tester.tap(addDay);
    await tester.pumpAndSettle();
  }

  for (var index = 0; index < (twoDays ? 2 : 1); index++) {
    final tile = find.byType(ScheduleFormTile).at(index);
    Finder within(Finder matching) =>
        find.descendant(of: tile, matching: matching);
    final date = within(find.text(EventFormFieldStrings.chooseDate));
    await tester.ensureVisible(date);
    await tester.tap(date);
    await tester.pumpAndSettle();
    final calendar = find.byType(DatePickerDialog);
    final dateLocalizations = MaterialLocalizations.of(
      tester.element(calendar),
    );
    if (index == 1) {
      await tester.tap(find.descendant(of: calendar, matching: find.text('6')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(dateLocalizations.okButtonLabel));
    await tester.pumpAndSettle();

    await _pickTime(
      tester,
      within(find.text(EventFormFieldStrings.chooseTime)).first,
      startHour,
    );
    await _pickTime(
      tester,
      within(find.text(EventFormFieldStrings.chooseTime)).last,
      '11',
    );
    final place = within(
      find.widgetWithText(TextFormField, EventFormFieldStrings.location),
    );
    final capacity = within(
      find.widgetWithText(TextFormField, EventFormFieldStrings.capacity),
    );
    await tester.ensureVisible(place);
    await tester.enterText(place, 'Phòng A');
    await tester.ensureVisible(capacity);
    await tester.enterText(capacity, '30');
    await tester.pumpAndSettle();
  }
}

Future<void> _pickTime(WidgetTester tester, Finder field, String hour) async {
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  final picker = find.byType(TimePickerDialog);
  final localizations = MaterialLocalizations.of(tester.element(picker));
  await tester.tap(find.byTooltip(localizations.inputTimeModeButtonLabel));
  await tester.pumpAndSettle();
  final inputs = find.descendant(of: picker, matching: find.byType(TextField));
  await tester.enterText(inputs.first, hour);
  await tester.enterText(inputs.last, '00');
  await tester.tap(find.text(localizations.okButtonLabel));
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, AppStrings.createEvent);
  await tester.ensureVisible(button);
  await tester.tap(button);
}
