import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/features/registrations/data/registration_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

const _registrationPath = '/schedules/21/registration';
const _participantsPath = '/schedules/21/registrations';
const _minePath = '/me/registrations';

const _registration = {
  'id': 80,
  'schedule_id': 21,
  'status': 'da_dang_ky',
  'registered_at': '04-12-2026 08:15:37',
  'cancelled_at': null,
};

const _registeredSchedule = {
  'id': 21,
  'date': '15-12-2026',
  'start_time': '09:30:45',
  'end_time': '11:00:00',
  'location': 'Phòng A',
  'capacity': 20,
  'registered_count': 5,
  'remaining_slots': 15,
  'status': 'da_ket_thuc',
  'my_registration': _registration,
  'can_register': false,
  'can_cancel_registration': false,
};

const _endedEvent = {
  'id': 12,
  'title': 'Hội thảo lập trình',
  'image_url': null,
  'status': 'da_ket_thuc',
  'created_at': '01-12-2026 08:15:00',
  'cancelled_at': null,
  'schedules': [_registeredSchedule],
};

const _nextPage = 'https://example.test/api/v1/me/registrations?page=3';

Map<String, dynamic> _page(List<Object?> items) => {
  'data': items,
  'meta': {'current_page': 2, 'per_page': 20, 'last_page': 3, 'total': 47},
  'links': {'next': _nextPage},
};

Response<Object?> _response(String path, int status, Object? json) => Response(
  requestOptions: RequestOptions(path: path),
  statusCode: status,
  data: json,
);

void main() {
  late _MockDio dio;
  late RegistrationRepository repository;

  setUpAll(() => initializeDateFormatting('vi'));

  setUp(() {
    dio = _MockDio();
    repository = RegistrationRepository(dio);
  });

  for (final statusCode in [200, 201]) {
    test('register sends no body and accepts HTTP $statusCode', () async {
      when(() => dio.post<Object?>(_registrationPath)).thenAnswer(
        (_) async =>
            _response(_registrationPath, statusCode, {'data': _registration}),
      );

      final registration = await repository.register(21);

      expect(registration.id, 80);
      expect(registration.scheduleId, 21);
      expect(registration.status, RegistrationStatus.active);
      expect(registration.registeredAt, '04-12-2026 08:15:37');
      expect(registration.cancelledAt, isNull);
      verify(() => dio.post<Object?>(_registrationPath)).called(1);
      verifyNoMoreInteractions(dio);
    });
  }

  test('cancels the registration using the exact PATCH payload', () async {
    const data = {'status': 'da_huy_dang_ky'};
    when(() => dio.patch<Object?>(_registrationPath, data: data)).thenAnswer(
      (_) async => _response(_registrationPath, 200, {
        'data': {
          ..._registration,
          ...data,
          'cancelled_at': '04-12-2026 09:00:00',
        },
      }),
    );

    final registration = await repository.cancel(21);

    expect(registration.id, 80);
    expect(registration.status, RegistrationStatus.cancelled);
    expect(registration.cancelledAt, '04-12-2026 09:00:00');
    verify(() => dio.patch<Object?>(_registrationPath, data: data)).called(1);
    verifyNoMoreInteractions(dio);
  });

  test(
    'mine keeps server pagination and registered schedules by event',
    () async {
      const query = {'page': 2};
      final response = _page([
        _endedEvent,
        {
          ..._endedEvent,
          'id': 13,
          'title': 'Hội thảo đã hủy',
          'status': 'da_huy',
          'cancelled_at': '06-12-2026 10:00:00',
          'schedules': [
            {
              ..._registeredSchedule,
              'id': 30,
              'date': '20-12-2026',
              'status': 'mo_dang_ky',
              'my_registration': {
                ..._registration,
                'id': 90,
                'schedule_id': 30,
              },
              'can_cancel_registration': true,
            },
          ],
        },
      ]);
      when(() => dio.get<Object?>(_minePath, queryParameters: query))
          .thenAnswer((_) async => _response(_minePath, 200, response));

      final page = await repository.mine(page: 2);

      expect(page.currentPage, 2);
      expect(page.lastPage, 3);
      expect(page.total, 47);
      expect(page.next, _nextPage);
      expect(page.items.map((event) => event.id), [12, 13]);
      expect(page.items.first.status, EventStatus.ended);
      expect(page.items.first.schedules.single.startTime, '09:30:45');
      expect(page.items.last.status, EventStatus.cancelled);
      expect(page.items.last.cancelledAt, '06-12-2026 10:00:00');
      final schedule = page.items.last.schedules.single;
      expect(schedule.id, 30);
      expect(schedule.canCancelRegistration, isTrue);
      expect(schedule.myRegistration?.status, RegistrationStatus.active);
      verify(() => dio.get<Object?>(_minePath, queryParameters: query))
          .called(1);
    },
  );

  test('preserves the SCHEDULE_FULL code and server message', () async {
    const message = 'Buổi này đã đủ số người đăng ký.';
    final response = _response(_registrationPath, 409, {
      'code': 'SCHEDULE_FULL',
      'message': message,
    });
    when(() => dio.post<Object?>(_registrationPath)).thenThrow(
      DioException.badResponse(
        requestOptions: response.requestOptions,
        statusCode: 409,
        response: response,
      ),
    );

    await expectLater(
      repository.register(21),
      throwsA(
        isA<ApiException>()
            .having((error) => error.httpStatus, 'httpStatus', 409)
            .having((error) => error.code, 'code', 'SCHEDULE_FULL')
            .having((error) => error.message, 'message', message),
      ),
    );
  });

  test(
    'participants calls the plural schedule endpoint and decodes its page',
    () async {
      const query = {'page': 2};
      when(() => dio.get<Object?>(_participantsPath, queryParameters: query))
          .thenAnswer(
            (_) async => _response(
              _participantsPath,
              200,
              _page([
                {
                  'id': 801,
                  'user': {
                    'id': 8,
                    'full_name': 'Nguyễn An',
                    'email': 'an@example.test',
                  },
                  'registered_at': '04-12-2026 00:15:37',
                },
              ]),
            ),
          );

      final page = await repository.participants(21, page: 2);

      expect(page.currentPage, 2);
      expect(page.perPage, 20);
      expect(page.total, 47);
      expect(page.items.single.id, 801);
      expect(page.items.single.userId, 8);
      expect(page.items.single.fullName, 'Nguyễn An');
      expect(page.items.single.email, 'an@example.test');
      expect(
        page.items.single.registeredAt,
        DateTime.utc(2026, 12, 3, 17, 15, 37),
      );
      verify(() => dio.get<Object?>(_participantsPath, queryParameters: query))
          .called(1);
      verifyNoMoreInteractions(dio);
    },
  );

  test(
    'reports an invalid response when the personal list omits schedules',
    () async {
      final incompleteEvent = {..._endedEvent}..remove('schedules');
      when(() => dio.get<Object?>(_minePath, queryParameters: {'page': 1}))
          .thenAnswer(
            (_) async => _response(_minePath, 200, _page([incompleteEvent])),
          );

      await expectLater(
        repository.mine(page: 1),
        throwsA(
          isA<ApiException>().having(
            (error) => error.code,
            'code',
            'INVALID_RESPONSE',
          ),
        ),
      );
    },
  );
}
