import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/participant_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/creator_model.dart';
import 'package:mobile/features/events/data/models/event_detail.dart';
import 'package:mobile/features/events/data/models/schedule_model.dart';
import 'package:mobile/features/registrations/data/models/participant_model.dart';
import 'package:mobile/features/registrations/data/registration_repository.dart';
import 'package:mobile/features/registrations/presentation/providers/participants_provider.dart';
import 'package:mobile/features/registrations/presentation/screens/schedule_participants_screen.dart';
import 'package:mocktail/mocktail.dart';

class _Events extends Mock implements EventRepository {}

class _Registrations extends Mock implements RegistrationRepository {}

class _SignedIn extends AuthController {
  _SignedIn(this._id);

  final int _id;

  @override
  AuthState build() => AuthState.authenticated(
    UserModel(id: _id, fullName: 'An', email: 'an@example.test', role: 'user'),
  );
}

const _eventId = 12;
const _scheduleId = 42;
const _ownerId = 1;
const _event = EventDetail(
  id: _eventId,
  title: 'Hội thảo đã hủy',
  status: EventStatus.cancelled,
  creator: CreatorModel(id: _ownerId, fullName: 'An', email: 'an@example.test'),
  version: 2,
  createdAt: '01-11-2026 08:00:00',
  updatedAt: '26-11-2026 08:00:00',
  cancelledAt: '26-11-2026 08:00:00',
  description: 'Chương trình hội thảo',
  schedules: [
    ScheduleModel(
      id: _scheduleId,
      date: '28-11-2026',
      startTime: '09:00:00',
      endTime: '11:00:00',
      location: 'Hội trường A',
      capacity: 50,
      registeredCount: 5,
      remainingSlots: 45,
      status: ScheduleStatus.ended,
      canRegister: false,
      canCancelRegistration: false,
    ),
  ],
  canEdit: false,
  canCancelEvent: false,
  canDelete: false,
);

ParticipantModel _participant(int id, String name, String email) =>
    ParticipantModel(
      id: id,
      userId: id + 100,
      fullName: name,
      email: email,
      registeredAt: DateTime.utc(2026, 11, 25, 22, 15),
    );

PageResult<ParticipantModel> _page({
  int page = 1,
  int perPage = 20,
  int total = 0,
  List<ParticipantModel> rows = const [],
}) {
  final lastPage = total == 0 ? 1 : (total / perPage).ceil();
  return PageResult(
    items: rows,
    currentPage: page,
    perPage: perPage,
    lastPage: lastPage,
    total: total,
    next: page < lastPage
        ? 'https://example.test/api/v1/schedules/42/registrations?page=${page + 1}'
        : null,
  );
}

Future<void> _openScreen(
  WidgetTester tester,
  _Registrations registrations, {
  int viewer = _ownerId,
  int scheduleId = _scheduleId,
}) async {
  tester.view.physicalSize = const Size(320, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final events = _Events();
  when(() => events.detail(_eventId)).thenAnswer((_) async => _event);
  final router = GoRouter(
    initialLocation: '/participants',
    routes: [
      GoRoute(
        path: '/participants',
        builder: (_, _) => ScheduleParticipantsScreen(
          eventId: _eventId,
          scheduleId: scheduleId,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(() => _SignedIn(viewer)),
        eventRepositoryProvider.overrideWithValue(events),
        registrationRepositoryProvider.overrideWithValue(registrations),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('vi'));

  test(
    'STT starts from the server page offset even after a short page',
    () async {
      final registrations = _Registrations();
      when(() => registrations.participants(_scheduleId, page: 1))
          .thenAnswer((_) async => _page());
      when(() => registrations.participants(_scheduleId, page: 3)).thenAnswer(
        (_) async => _page(
          page: 3,
          perPage: 7,
          total: 17,
          rows: [
            _participant(1, 'Nguyễn An', 'an@example.test'),
            _participant(2, 'Nguyễn Bình', 'binh@example.test'),
          ],
        ),
      );

      final container = ProviderContainer.test(
        overrides: [
          registrationRepositoryProvider.overrideWithValue(registrations),
        ],
      );
      final provider = participantsProvider(_scheduleId);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      final page = await container.read(provider.notifier).fetchPage(null, 3);

      expect(page.items.map((row) => row.number), [15, 16]);
      expect(page.total, 17);
    },
  );

  testWidgets(
    'owner can review an ended day of a cancelled event and retry page 2',
    (tester) async {
      final registrations = _Registrations();
      const longName = 'Nguyễn Minh Phương';
      const longEmail = 'very.long.address@example.test';
      when(() => registrations.participants(_scheduleId, page: 1)).thenAnswer(
        (_) async => _page(
          total: 2,
          perPage: 1,
          rows: [_participant(5, longName, longEmail)],
        ),
      );
      var pageTwoAttempts = 0;
      when(() => registrations.participants(_scheduleId, page: 2))
          .thenAnswer((_) async {
            if (pageTwoAttempts++ == 0) throw const NetworkException();
            return _page(
              page: 2,
              perPage: 1,
              total: 2,
              rows: [_participant(6, 'Nguyễn Bình', 'binh@example.test')],
            );
          });
      await _openScreen(tester, registrations);

      expect(find.text(_event.title), findsOneWidget);
      expect(find.textContaining('28/11/2026'), findsOneWidget);
      expect(find.text(ParticipantStrings.total(2)), findsOneWidget);
      expect(find.text(longName), findsOneWidget);
      expect(find.text(longEmail), findsOneWidget);
      expect(find.text('26/11/2026\n05:15'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      await tester.tap(find.text(ParticipantStrings.loadMore));
      await tester.pumpAndSettle();
      expect(find.text(longName), findsOneWidget);
      expect(find.text(AppStrings.networkUnavailable), findsOneWidget);
      await tester.tap(find.text(AppStrings.tryAgain));
      await tester.pumpAndSettle();
      expect(find.text('Nguyễn Bình'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text(ParticipantStrings.total(2)), findsOneWidget);
      expect(find.text(ParticipantStrings.loadMore), findsNothing);
      expect(tester.takeException(), isNull);
      verify(() => registrations.participants(_scheduleId, page: 1)).called(1);
      verify(() => registrations.participants(_scheduleId, page: 2)).called(2);
    },
  );

  testWidgets('empty table uses the server total for the selected schedule', (
    tester,
  ) async {
    final registrations = _Registrations();
    when(() => registrations.participants(_scheduleId, page: 1))
        .thenAnswer((_) async => _page());
    await _openScreen(tester, registrations);

    expect(find.text(ParticipantStrings.total(0)), findsOneWidget);
    expect(find.text(ParticipantStrings.noParticipants), findsOneWidget);
    expect(find.text(ParticipantStrings.listTitle), findsOneWidget);
    expect(find.text(ParticipantStrings.loadMore), findsNothing);
  });

  testWidgets('direct link checks who owns the event before fetching names', (
    tester,
  ) async {
    final registrations = _Registrations();
    await _openScreen(tester, registrations, viewer: 99);

    expect(find.text(ParticipantStrings.ownerOnly), findsOneWidget);
    expect(find.text(ParticipantStrings.listTitle), findsNothing);
    verifyZeroInteractions(registrations);
  });

  testWidgets('direct link must select a schedule belonging to this event', (
    tester,
  ) async {
    final registrations = _Registrations();
    await _openScreen(tester, registrations, scheduleId: 99);

    expect(find.text(ParticipantStrings.missingSchedule), findsOneWidget);
    expect(find.text(ParticipantStrings.listTitle), findsNothing);
    verifyZeroInteractions(registrations);
  });
}
