import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/creator_model.dart';
import 'package:mobile/features/events/data/models/event_detail.dart';
import 'package:mobile/features/events/data/models/event_summary.dart';
import 'package:mobile/features/events/data/models/schedule_model.dart';
import 'package:mobile/features/events/presentation/providers/event_detail_provider.dart';
import 'package:mobile/features/events/presentation/providers/explore_provider.dart';
import 'package:mobile/features/registrations/data/models/registered_event.dart';
import 'package:mobile/features/registrations/data/models/registration_model.dart';
import 'package:mobile/features/registrations/data/registration_repository.dart';
import 'package:mobile/features/registrations/presentation/providers/my_registrations_provider.dart';
import 'package:mobile/features/registrations/presentation/providers/registration_actions_provider.dart';
import 'package:mocktail/mocktail.dart';

class _Events extends Mock implements EventRepository {}

class _Registrations extends Mock implements RegistrationRepository {}

class _SignedInAuth extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
    UserModel(id: 10, fullName: 'An', email: 'an@example.test', role: 'user'),
  );
}

const _eventId = 12;
const _scheduleId = 19;
const _when = '01-12-2026 09:00:00';
final _actions = registrationActionsProvider(_eventId);
final _detail = eventDetailProvider(_eventId);

const _active = RegistrationModel(
  id: 1,
  scheduleId: _scheduleId,
  status: RegistrationStatus.active,
  registeredAt: _when,
);

const _cancelled = RegistrationModel(
  id: 1,
  scheduleId: _scheduleId,
  status: RegistrationStatus.cancelled,
  registeredAt: _when,
  cancelledAt: _when,
);

EventDetail _event({bool isFull = false}) => EventDetail(
  id: _eventId,
  title: 'Hội thảo',
  status: EventStatus.open,
  createdAt: _when,
  description: 'Lịch mẫu',
  creator: const CreatorModel(
    id: 11,
    fullName: 'Người tổ chức',
    email: 'owner@example.test',
  ),
  version: 1,
  updatedAt: _when,
  schedules: [
    ScheduleModel(
      id: _scheduleId,
      date: '10-12-2026',
      startTime: '08:00:00',
      endTime: '10:00:00',
      location: 'Phòng A',
      capacity: 1,
      registeredCount: isFull ? 1 : 0,
      remainingSlots: isFull ? 0 : 1,
      status: isFull ? ScheduleStatus.full : ScheduleStatus.open,
      canRegister: !isFull,
      canCancelRegistration: false,
    ),
  ],
  canEdit: false,
  canCancelEvent: false,
  canDelete: false,
);

EventSummary _summary(String title) => EventSummary(
  id: _eventId,
  title: title,
  status: EventStatus.open,
  createdAt: _when,
  representativeSchedule: const RepresentativeSchedule(
    id: _scheduleId,
    date: '10-12-2026',
    startTime: '08:00:00',
    endTime: '10:00:00',
    location: 'Phòng A',
  ),
);

PageResult<T> _page<T>([List<T> items = const []]) => PageResult(
  items: items,
  currentPage: 1,
  perPage: 20,
  lastPage: 1,
  total: items.length,
  next: null,
);

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late _Registrations registrations;
  late _Events events;
  late ProviderContainer container;

  setUp(() {
    registrations = _Registrations();
    events = _Events();
    container = ProviderContainer(
      overrides: [
        registrationRepositoryProvider.overrideWithValue(registrations),
        eventRepositoryProvider.overrideWithValue(events),
        authProvider.overrideWith(_SignedInAuth.new),
      ],
    );
    addTearDown(container.dispose);
  });

  test(
    'blocks a second write and keeps the lock until detail is reloaded',
    () async {
      container.listen(_actions, (_, _) {});
      final detailAfterWrite = Completer<EventDetail>();
      var reads = 0;
      when(() => events.detail(_eventId)).thenAnswer((_) async {
        return ++reads == 1 ? _event() : detailAfterWrite.future;
      });
      container.listen(_detail, (_, _) {});
      await container.read(_detail.future);

      final response = Completer<RegistrationModel>();
      when(() => registrations.register(_scheduleId))
          .thenAnswer((_) => response.future);
      final controller = container.read(_actions.notifier);
      final result = controller.register(_scheduleId);
      expect(container.read(_actions).isSubmitting, isTrue);
      expect(await controller.cancel(25), isNull);
      expect(reads, 1);

      response.complete(_active);
      await _flush();
      expect(reads, 2);
      expect(container.read(_actions).isSubmitting, isTrue);
      expect(await controller.register(_scheduleId), isNull);

      detailAfterWrite.complete(_event(isFull: true));
      expect(await result, same(_active));
      expect(container.read(_actions).isSubmitting, isFalse);
      verify(() => registrations.register(_scheduleId)).called(1);
      verifyNever(() => registrations.cancel(25));
    },
  );

  test(
    'reloads full detail before rethrowing the server seat conflict',
    () async {
      container.listen(_actions, (_, _) {});
      final updated = Completer<EventDetail>();
      var reads = 0;
      when(() => events.detail(_eventId)).thenAnswer((_) async {
        return ++reads == 1 ? _event() : updated.future;
      });
      container.listen(_detail, (_, _) {});
      await container.read(_detail.future);

      const full = ApiException(
        httpStatus: 409,
        code: 'SCHEDULE_FULL',
        message: 'Buổi đã đủ người đăng ký.',
      );
      when(() => registrations.register(_scheduleId)).thenThrow(full);
      final failure = expectLater(
        container.read(_actions.notifier).register(_scheduleId),
        throwsA(same(full)),
      );
      await _flush();

      expect(reads, 2);
      expect(container.read(_actions).isSubmitting, isTrue);
      updated.complete(_event(isFull: true));
      await failure;

      final current = (await container.read(_detail.future)).schedules.single;
      expect(current.status, ScheduleStatus.full);
      expect(current.canRegister, isFalse);
      expect(container.read(_actions).isSubmitting, isFalse);
    },
  );

  test(
    'supersedes a pending Explore read and refreshes My registrations',
    () async {
      final outdated = Completer<PageResult<EventSummary>>();
      var filteredReads = 0;
      when(() => events.discover(page: 1, query: ''))
          .thenAnswer((_) async => _page<EventSummary>());
      when(
        () => events.discover(
          page: 1,
          query: 'Hội thảo',
          status: EventStatus.open,
        ),
      ).thenAnswer((_) async {
        return ++filteredReads == 1
            ? outdated.future
            : _page([_summary('Dữ liệu sau khi ghi')]);
      });
      when(() => registrations.mine(page: 1))
          .thenAnswer((_) async => _page<RegisteredEvent>());
      when(() => registrations.cancel(_scheduleId))
          .thenAnswer((_) async => _cancelled);
      container.listen(exploreProvider, (_, _) {});
      container.listen(myRegistrationsProvider, (_, _) {});
      final popup = container.listen(_actions, (_, _) {});
      await _flush();

      const filter = ExploreFilters(
        query: 'Hội thảo',
        status: EventStatus.open,
      );
      final first = container
          .read(exploreProvider.notifier)
          .applyFilters(filter);
      final cancellation = container
          .read(_actions.notifier)
          .cancel(_scheduleId);
      popup.close();
      expect(await cancellation, same(_cancelled));
      await _flush();
      expect(container.read(exploreProvider).filters, filter);
      expect(
        container.read(exploreProvider).items.single.title,
        'Dữ liệu sau khi ghi',
      );
      outdated.complete(_page([_summary('Dữ liệu cũ')]));
      await first;

      expect(
        container.read(exploreProvider).items.single.title,
        'Dữ liệu sau khi ghi',
      );
      verify(() => registrations.mine(page: 1)).called(2);
      verify(
        () => events.discover(
          page: 1,
          query: 'Hội thảo',
          status: EventStatus.open,
        ),
      ).called(2);
    },
  );

  test(
    'returns the successful write when subsequent detail cannot be loaded',
    () async {
      container.listen(_actions, (_, _) {});
      var reads = 0;
      when(() => events.detail(_eventId)).thenAnswer((_) async {
        if (++reads == 1) return _event();
        throw const NetworkException();
      });
      container.listen(_detail, (_, _) {});
      await container.read(_detail.future);
      when(() => registrations.register(_scheduleId))
          .thenAnswer((_) async => _active);

      expect(
        await container.read(_actions.notifier).register(_scheduleId),
        same(_active),
      );
      expect(container.read(_detail).error, isA<NetworkException>());
      expect(container.read(_actions).isSubmitting, isFalse);
    },
  );

  testWidgets('rate limit blocks mutation until Retry-After expires', (
    tester,
  ) async {
    container.listen(_actions, (_, _) {});
    const throttled = ApiException(
      httpStatus: 429,
      code: 'TOO_MANY_REQUESTS',
      message: 'Thử lại sau 2 giây.',
      retryAfter: 2,
    );
    when(() => registrations.register(_scheduleId)).thenThrow(throttled);
    final controller = container.read(_actions.notifier);
    await expectLater(
      controller.register(_scheduleId),
      throwsA(same(throttled)),
    );

    expect(container.read(_actions).retryAfterSeconds, 2);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(_actions).retryAfterSeconds, 1);
    expect(await controller.cancel(25), isNull);
    verifyNever(() => registrations.cancel(25));

    await tester.pump(const Duration(seconds: 1));
    expect(container.read(_actions).retryAfterSeconds, 0);
    when(() => registrations.register(_scheduleId))
        .thenAnswer((_) async => _active);
    expect(await controller.register(_scheduleId), same(_active));
  });
}
