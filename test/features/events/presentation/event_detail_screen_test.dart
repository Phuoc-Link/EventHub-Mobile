import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/event_owner_strings.dart';
import 'package:mobile/core/constants/participant_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/creator_model.dart';
import 'package:mobile/features/events/data/models/event_detail.dart';
import 'package:mobile/features/events/data/models/schedule_model.dart';
import 'package:mobile/features/events/presentation/screens/event_detail_screen.dart';
import 'package:mobile/features/registrations/data/models/registration_model.dart';
import 'package:mobile/features/registrations/data/registration_repository.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements EventRepository {}

class _Registrations extends Mock implements RegistrationRepository {}

class _SignedIn extends AuthController {
  _SignedIn(this.userId);

  final int userId;

  @override
  AuthState build() => AuthState.authenticated(
    UserModel(
      id: userId,
      fullName: 'An',
      email: 'an@example.test',
      role: 'user',
    ),
  );
}

const _past = ScheduleModel(
  id: 11,
  date: '04-12-2026',
  startTime: '08:00:35',
  endTime: '09:00:00',
  location: 'Phòng A',
  capacity: 20,
  registeredCount: 3,
  remainingSlots: 17,
  status: ScheduleStatus.ended,
  canRegister: false,
  canCancelRegistration: false,
);

const _ongoing = ScheduleModel(
  id: 12,
  date: '05-12-2026',
  startTime: '09:15:12',
  endTime: '11:00:30',
  location: 'Phòng B',
  capacity: 10,
  registeredCount: 2,
  remainingSlots: 8,
  status: ScheduleStatus.ongoing,
  myRegistration: RegistrationModel(
    id: 91,
    scheduleId: 12,
    status: RegistrationStatus.active,
    registeredAt: '27-11-2026 00:00:00',
  ),
  canRegister: false,
  canCancelRegistration: false,
);

const _full = ScheduleModel(
  id: 13,
  date: '06-12-2026',
  startTime: '10:00:00',
  endTime: '12:00:00',
  location: 'Phòng C',
  capacity: 5,
  registeredCount: 5,
  remainingSlots: 0,
  status: ScheduleStatus.full,
  canRegister: false,
  canCancelRegistration: false,
);

const _confirmedRegistration = RegistrationModel(
  id: 92,
  scheduleId: 13,
  status: RegistrationStatus.active,
  registeredAt: '01-12-2026 09:00:00',
);

const _cancelledRegistration = RegistrationModel(
  id: 92,
  scheduleId: 13,
  status: RegistrationStatus.cancelled,
  registeredAt: '01-12-2026 09:00:00',
  cancelledAt: '01-12-2026 09:05:00',
);

ScheduleModel _bookable({
  RegistrationModel? registration,
  bool eventCancelled = false,
  String? googlePlaceId,
}) {
  final active = registration?.status == RegistrationStatus.active;
  return ScheduleModel(
    id: _full.id,
    date: _full.date,
    startTime: _full.startTime,
    endTime: _full.endTime,
    location: _full.location,
    googlePlaceId: googlePlaceId,
    capacity: 5,
    registeredCount: active ? 1 : 0,
    remainingSlots: active ? 4 : 5,
    status: eventCancelled ? ScheduleStatus.ended : ScheduleStatus.open,
    myRegistration: registration,
    canRegister: !active && !eventCancelled,
    canCancelRegistration: active,
  );
}

EventDetail _event({
  List<ScheduleModel> schedules = const [_past, _ongoing, _full],
  EventStatus status = EventStatus.closed,
  bool canEdit = false,
  bool canCancelEvent = false,
  bool canDelete = false,
}) {
  return EventDetail(
    id: 7,
    title: 'Hội thảo thiết kế',
    description: 'Thực hành trên tình huống thực tế.',
    creator: const CreatorModel(
      id: 99,
      fullName: 'Người tổ chức mẫu',
      email: 'owner@example.test',
    ),
    status: status,
    createdAt: '28-11-2026 14:00:00',
    updatedAt: '28-11-2026 14:00:00',
    version: 1,
    schedules: schedules,
    canEdit: canEdit,
    canCancelEvent: canCancelEvent,
    canDelete: canDelete,
  );
}

Future<void> _show(
  WidgetTester tester,
  EventRepository repository, {
  int? fromSchedule,
  int viewerId = 1,
  RegistrationRepository? registrations,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final router = GoRouter(
    initialLocation: '/events/7',
    routes: [
      GoRoute(
        path: '/explore',
        builder: (_, _) => const Scaffold(body: Text(AppStrings.explore)),
      ),
      GoRoute(
        path: '/events/7',
        builder: (_, _) =>
            EventDetailScreen(eventId: 7, initialScheduleId: fromSchedule),
      ),
      GoRoute(
        path: '/events/:eventId/edit',
        builder: (_, state) =>
            Scaffold(body: Text('Sửa #${state.pathParameters['eventId']}')),
      ),
      GoRoute(
        path: '/events/:eventId/schedules/:scheduleId/participants',
        builder: (_, state) => Scaffold(
          body: Text(
            '${state.pathParameters['eventId']}/'
            '${state.pathParameters['scheduleId']}',
          ),
        ),
      ),
      GoRoute(
        path: '/manage',
        builder: (_, _) => const Scaffold(body: Text(AppStrings.manageEvents)),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        eventRepositoryProvider.overrideWithValue(repository),
        if (registrations != null)
          registrationRepositoryProvider.overrideWithValue(registrations),
        appConfigProvider.overrideWithValue(
          AppConfig.fromBaseUrl('https://eventhub.example.test'),
        ),
        authProvider.overrideWith(() => _SignedIn(viewerId)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _showOwnerActions(WidgetTester tester) async {
  await tester.drag(find.byType(ListView), const Offset(0, -500));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('vi'));

  testWidgets('opens directions only for the selected linked schedule', (
    tester,
  ) async {
    const channel = MethodChannel('com.example.mobile/maps');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final repository = _Repository();
    final linked = _bookable(googlePlaceId: 'ChIJ_eventhub_13');
    when(() => repository.detail(7))
        .thenAnswer((_) async => _event(schedules: [_past, linked]));
    await _show(tester, repository, fromSchedule: _past.id);
    expect(find.text(AppStrings.openDirections), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, '06/12'));
    await tester.pumpAndSettle();
    final directions = find.text(AppStrings.openDirections);
    await tester.ensureVisible(directions);
    await tester.tap(directions);
    await tester.pumpAndSettle();

    expect(calls.single.method, 'openDirections');
    expect(calls.single.arguments, {
      'destination': linked.location,
      'placeId': linked.googlePlaceId,
    });
  });

  testWidgets('chọn ngày trên thẻ rồi cập nhật lịch và thanh cuối', (
    tester,
  ) async {
    final repository = _Repository();
    when(() => repository.detail(7)).thenAnswer((_) async => _event());
    await _show(tester, repository, fromSchedule: _past.id);

    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '04/12'))
          .selected,
      isTrue,
    );
    expect(find.text('Phòng A'), findsOneWidget);
    expect(find.text('Đã kết thúc'), findsOneWidget);
    expect(find.text(ParticipantStrings.title), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, '05/12'));
    await tester.pumpAndSettle();
    expect(find.text('Phòng B'), findsOneWidget);
    expect(find.text('09:15 – 11:00'), findsOneWidget);
    expect(find.text('2 / 10 chỗ đã đăng ký'), findsOneWidget);
    expect(find.text('Đang diễn ra'), findsOneWidget);
    expect(find.text(AppStrings.alreadyRegistered), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '06/12'));
    await tester.pumpAndSettle();
    expect(find.text('Đã đầy'), findsOneWidget);
    expect(find.text(AppStrings.alreadyRegistered), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Đăng ký'), findsNothing);
    verify(() => repository.detail(7)).called(1);
  });

  testWidgets('chọn buổi chưa kết thúc đầu tiên nếu ID gợi ý không còn', (
    tester,
  ) async {
    final repository = _Repository();
    when(() => repository.detail(7)).thenAnswer((_) async => _event());
    await _show(tester, repository, fromSchedule: 999);

    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '05/12'))
          .selected,
      isTrue,
    );
    expect(find.text('Phòng B'), findsOneWidget);
  });

  testWidgets(
    'hiện ngày đầu khi toàn bộ lịch đã kết thúc và ẩn thanh người tham gia đối với chủ',
    (tester) async {
      final repository = _Repository();
      when(() => repository.detail(7)).thenAnswer(
        (_) async => _event(schedules: [_past], status: EventStatus.ended),
      );
      await _show(tester, repository, viewerId: 99);

      expect(find.text('Phòng A'), findsOneWidget);
      expect(find.text('04/12/2026'), findsNothing);
      expect(find.text('Đã kết thúc'), findsOneWidget);
    },
  );

  testWidgets('trạng thái hủy ở cấp sự kiện xuất hiện trong thanh cuối', (
    tester,
  ) async {
    final repository = _Repository();
    when(() => repository.detail(7))
        .thenAnswer((_) async => _event(status: EventStatus.cancelled));
    await _show(tester, repository, fromSchedule: _full.id);

    expect(find.text('Đã hủy'), findsNWidgets(2));
    expect(find.text('Đã đầy'), findsNothing);
  });

  testWidgets('chi tiết 404 có nút quay lại Khám phá', (tester) async {
    final repository = _Repository();
    when(() => repository.detail(7)).thenThrow(
      const ApiException(
        httpStatus: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy.',
      ),
    );
    await _show(tester, repository);

    expect(find.text(AppStrings.eventNotFound), findsOneWidget);
    await tester.tap(find.text(AppStrings.goBack));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.explore), findsOneWidget);
  });

  testWidgets('chi tiết chờ đủ Retry-After trước khi cho thử lại', (
    tester,
  ) async {
    final repository = _Repository();
    when(() => repository.detail(7)).thenThrow(
      const ApiException(
        httpStatus: 429,
        code: 'TOO_MANY_REQUESTS',
        message: 'Thử lại sau.',
        retryAfter: 2,
      ),
    );
    await _show(tester, repository);

    final retryButton = find.widgetWithText(
      OutlinedButton,
      AppStrings.tryAgain,
    );
    expect(tester.widget<OutlinedButton>(retryButton).onPressed, isNull);
    expect(find.text(AppStrings.retryAfter(2)), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<OutlinedButton>(retryButton).onPressed, isNotNull);
    when(() => repository.detail(7)).thenAnswer((_) async => _event());
    await tester.tap(retryButton);
    await tester.pumpAndSettle();
    expect(find.text('Hội thảo thiết kế'), findsOneWidget);
  });

  testWidgets('đăng ký, xác nhận hủy và đăng ký lại cùng buổi', (tester) async {
    final events = _Repository();
    final registrations = _Registrations();
    RegistrationModel? current;
    when(() => events.detail(7)).thenAnswer(
      (_) async => _event(
        schedules: [
          _ongoing,
          _bookable(registration: current),
        ],
      ),
    );
    when(() => registrations.register(_full.id)).thenAnswer((_) async {
      current = _confirmedRegistration;
      return _confirmedRegistration;
    });
    when(() => registrations.cancel(_full.id)).thenAnswer((_) async {
      current = _cancelledRegistration;
      return _cancelledRegistration;
    });
    await _show(
      tester,
      events,
      fromSchedule: _full.id,
      registrations: registrations,
    );

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.registerSchedule),
    );
    await tester.pumpAndSettle();
    expect(find.text('Còn 4 chỗ'), findsOneWidget);
    final cancel = find.widgetWithText(
      OutlinedButton,
      AppStrings.cancelRegistration,
    );

    await tester.tap(cancel);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.keepRegistration));
    await tester.pumpAndSettle();
    verifyNever(() => registrations.cancel(_full.id));

    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(
      find.text(AppStrings.registrationCancellationQuestion('06/12/2026')),
      findsOneWidget,
    );
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.cancelRegistration),
    );
    await tester.pumpAndSettle();
    expect(find.text('Còn 5 chỗ'), findsOneWidget);
    expect(
      find.text(AppStrings.registrationCancelled('06/12/2026')),
      findsOneWidget,
    );

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.registerScheduleAgain),
    );
    await tester.pumpAndSettle();
    expect(cancel, findsOneWidget);
    expect(find.text('Còn 4 chỗ'), findsOneWidget);
    verify(() => registrations.register(_full.id)).called(2);
    verify(() => registrations.cancel(_full.id)).called(1);
    verify(() => events.detail(7)).called(4);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('xung đột chỗ cuối tải lại chi tiết và ẩn nút Đăng ký', (
    tester,
  ) async {
    final events = _Repository();
    final registrations = _Registrations();
    var filledBySomeoneElse = false;
    const warning = 'Buổi này đã đủ người đăng ký.';
    when(() => events.detail(7)).thenAnswer(
      (_) async =>
          _event(schedules: [filledBySomeoneElse ? _full : _bookable()]),
    );
    when(() => registrations.register(_full.id)).thenAnswer((_) async {
      filledBySomeoneElse = true;
      throw const ApiException(
        httpStatus: 409,
        code: 'SCHEDULE_FULL',
        message: warning,
      );
    });
    await _show(tester, events, registrations: registrations);

    final register = find.widgetWithText(
      FilledButton,
      AppStrings.registerSchedule,
    );
    await tester.tap(register);
    await tester.pumpAndSettle();
    expect(find.text(warning), findsOneWidget);
    expect(find.text('Đã đầy'), findsOneWidget);
    expect(register, findsNothing);
    verify(() => events.detail(7)).called(2);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('sự kiện đã hủy vẫn cho hủy đăng ký khi server cho phép', (
    tester,
  ) async {
    final events = _Repository();
    when(() => events.detail(7)).thenAnswer(
      (_) async => _event(
        status: EventStatus.cancelled,
        schedules: [
          _bookable(registration: _confirmedRegistration, eventCancelled: true),
        ],
      ),
    );
    await _show(tester, events);

    expect(find.text('Đã hủy'), findsNWidgets(2));
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, AppStrings.cancelRegistration),
          )
          .onPressed,
      isNotNull,
    );
    expect(
      find.widgetWithText(FilledButton, AppStrings.registerSchedule),
      findsNothing,
    );
  });

  testWidgets('chủ sự kiện được sửa theo cờ API khi buổi tương lai đã đầy', (
    tester,
  ) async {
    final events = _Repository();
    when(() => events.detail(7)).thenAnswer(
      (_) async => _event(
        schedules: [_past, _full],
        canEdit: true,
        canCancelEvent: true,
      ),
    );
    await _show(tester, events, viewerId: 99);
    await _showOwnerActions(tester);

    final edit = find.widgetWithText(OutlinedButton, EventOwnerStrings.edit);
    expect(edit, findsOneWidget);
    expect(find.text(EventOwnerStrings.cancel), findsOneWidget);
    expect(find.text(EventOwnerStrings.delete), findsNothing);
    await tester.tap(edit);
    await tester.pumpAndSettle();

    expect(find.text('Sửa #7'), findsOneWidget);
  });

  testWidgets('chủ mở danh sách đúng ngày kể cả khi sự kiện đã hủy', (
    tester,
  ) async {
    final events = _Repository();
    when(() => events.detail(7)).thenAnswer(
      (_) async =>
          _event(status: EventStatus.cancelled, schedules: [_past, _full]),
    );
    await _show(tester, events, viewerId: 99, fromSchedule: _full.id);

    await tester.tap(find.widgetWithText(ChoiceChip, '04/12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ParticipantStrings.title));
    await tester.pumpAndSettle();

    expect(find.text('7/11'), findsOneWidget);
  });

  testWidgets('hủy sự kiện cần xác nhận và tải lại chi tiết sau thành công', (
    tester,
  ) async {
    final events = _Repository();
    var cancelled = false;
    final cancelledEvent = _event(
      status: EventStatus.cancelled,
      schedules: [_past, _full],
    );
    when(() => events.detail(7)).thenAnswer(
      (_) async => cancelled
          ? cancelledEvent
          : _event(
              schedules: [_past, _full],
              canCancelEvent: true,
              canEdit: true,
            ),
    );
    when(() => events.cancel(7)).thenAnswer((_) async {
      cancelled = true;
      return cancelledEvent;
    });
    await _show(tester, events, viewerId: 99);
    await _showOwnerActions(tester);

    final cancel = find.widgetWithText(
      OutlinedButton,
      EventOwnerStrings.cancel,
    );
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.text(EventOwnerStrings.cancelDescription), findsOneWidget);
    await tester.tap(find.text(EventOwnerStrings.keepEvent));
    await tester.pumpAndSettle();
    verifyNever(() => events.cancel(7));

    await tester.tap(cancel);
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, EventOwnerStrings.cancel),
    );
    await tester.pumpAndSettle();

    expect(find.text(EventOwnerStrings.cancelled), findsOneWidget);
    expect(cancel, findsNothing);
    expect(find.text(EventOwnerStrings.edit), findsNothing);
    verify(() => events.cancel(7)).called(1);
    verify(() => events.detail(7)).called(2);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('xung đột khi xóa ẩn nút đến khi tải lại và có quyền xóa', (
    tester,
  ) async {
    final events = _Repository();
    var canDelete = true;
    const warning = 'Sự kiện vẫn còn người đăng ký.';
    when(() => events.detail(7)).thenAnswer(
      (_) async => _event(
        status: EventStatus.cancelled,
        schedules: [
          ScheduleModel(
            id: _past.id,
            date: _past.date,
            startTime: _past.startTime,
            endTime: _past.endTime,
            location: _past.location,
            capacity: 20,
            registeredCount: canDelete ? 0 : 1,
            remainingSlots: canDelete ? 20 : 19,
            status: ScheduleStatus.ended,
            canRegister: false,
            canCancelRegistration: false,
          ),
        ],
        canDelete: canDelete,
      ),
    );
    when(() => events.delete(7)).thenAnswer((_) async {
      canDelete = false;
      throw const ApiException(
        httpStatus: 409,
        code: 'EVENT_HAS_ACTIVE_REGISTRATIONS',
        message: warning,
      );
    });
    await _show(tester, events, viewerId: 99);
    await _showOwnerActions(tester);

    final delete = find.widgetWithText(
      OutlinedButton,
      EventOwnerStrings.delete,
    );
    final confirm = find.widgetWithText(FilledButton, EventOwnerStrings.delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text(EventOwnerStrings.deleteDescription), findsOneWidget);
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(find.text(warning), findsOneWidget);
    expect(find.text('1 / 20 chỗ đã đăng ký'), findsOneWidget);
    expect(delete, findsNothing);
    verify(() => events.detail(7)).called(2);

    canDelete = true;
    await tester.tap(find.byTooltip(EventOwnerStrings.reloadDetails));
    await tester.pumpAndSettle();
    await _showOwnerActions(tester);
    expect(delete, findsOneWidget);
    verify(() => events.detail(7)).called(1);

    when(() => events.delete(7)).thenAnswer((_) async {});
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.manageEvents), findsOneWidget);
    expect(find.text(EventOwnerStrings.deleted), findsOneWidget);
    verify(() => events.delete(7)).called(2);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
