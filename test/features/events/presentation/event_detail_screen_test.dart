import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/constants/app_strings.dart';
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
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements EventRepository {}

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

EventDetail _event({
  List<ScheduleModel> schedules = const [_past, _ongoing, _full],
  EventStatus status = EventStatus.closed,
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
    canEdit: false,
    canCancelEvent: false,
    canDelete: false,
  );
}

Future<void> _show(
  WidgetTester tester,
  EventRepository repository, {
  int? fromSchedule,
  int viewerId = 1,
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
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        eventRepositoryProvider.overrideWithValue(repository),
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

void main() {
  setUpAll(() => initializeDateFormatting('vi'));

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
}
