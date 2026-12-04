import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/constants/app_enums.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/create_event_input.dart';
import 'package:mobile/features/events/data/models/event_image.dart';
import 'package:mobile/features/events/data/models/update_event_input.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

const _summaryFields = {
  'id': 12,
  'title': 'Hội thảo lập trình',
  'image_url': null,
  'status': 'mo_dang_ky',
  'created_at': '01-12-2026 08:15:00',
  'cancelled_at': null,
  'extra_field': true,
};

const _representativeSchedule = {
  'id': 21,
  'date': '15-12-2026',
  'start_time': '09:30:45',
  'end_time': '11:00:00',
  'location': 'Phòng A',
};

const _schedule = {
  ..._representativeSchedule,
  'capacity': 20,
  'registered_count': 5,
  'remaining_slots': 15,
  'status': 'mo_dang_ky',
  'my_registration': null,
  'can_register': true,
  'can_cancel_registration': false,
};

final _detail = {
  ..._summaryFields,
  'description': 'Học theo nhóm.',
  'creator': {
    'id': 7,
    'full_name': 'Nguyễn An',
    'email': 'an@example.test',
    'avatar_url': null,
  },
  'version': 3,
  'updated_at': '02-12-2026 12:45:30',
  'schedules': [
    _schedule,
    {
      ..._schedule,
      'id': 22,
      'google_place_id': 'place-room-b',
      'date': '16-12-2026',
      'status': 'trang_thai_moi',
      'my_registration': {
        'id': 80,
        'schedule_id': 22,
        'status': 'da_huy_dang_ky',
        'registered_at': '05-12-2026 09:00:00',
        'cancelled_at': '07-12-2026 10:10:00',
      },
      'can_register': false,
      'can_cancel_registration': false,
    },
  ],
  'can_edit': true,
  'can_cancel_event': true,
  'can_delete': false,
};

const _createInput = CreateEventInput(
  title: 'Hội thảo lập trình',
  description: 'Học theo nhóm.',
  schedules: [
    CreateScheduleInput(
      date: '15-12-2026',
      startTime: '09:30:45',
      endTime: '11:00:00',
      location: 'Phòng A',
      capacity: 20,
    ),
  ],
);

Map<String, dynamic> _page(Object? item, {String? next}) => {
  'data': [item],
  'meta': {'current_page': 1, 'per_page': 9, 'last_page': 2, 'total': 12},
  'links': {
    'first': 'https://example.test/api/v1/events?page=1',
    'last': 'https://example.test/api/v1/events?page=2',
    'prev': null,
    'next': next,
  },
};

Response<Object?> _response(String path, int status, Object? json) => Response(
  requestOptions: RequestOptions(path: path),
  statusCode: status,
  data: json,
);

void main() {
  late _MockDio dio;
  late EventRepository repository;

  setUpAll(() => initializeDateFormatting('vi'));

  setUp(() {
    dio = _MockDio();
    repository = EventRepository(dio);
  });

  test(
    'autocomplete sends the query in JSON and parses Google suggestions',
    () async {
      when(
        () => dio.post<Object?>(
          '/places/autocomplete',
          data: {'query': 'Nhà văn'},
          cancelToken: null,
        ),
      ).thenAnswer(
        (_) async => _response('/places/autocomplete', 200, {
          'data': [
            {
              'place_id': 'place-venue-a',
              'main_text': 'Nhà văn hóa',
              'secondary_text': 'Cần Thơ',
            },
          ],
        }),
      );

      final result = (await repository.autocompletePlaces('Nhà văn')).single;
      expect(result.placeId, 'place-venue-a');
      expect(result.mainText, 'Nhà văn hóa');
      expect(result.secondaryText, 'Cần Thơ');
    },
  );

  test('discovery parses its own schedule and pagination metadata', () async {
    const next = 'https://example.test/api/v1/events?page=2';
    when(() => dio.get<Object?>('/events', queryParameters: {'page': 1}))
        .thenAnswer(
          (_) async => _response(
            '/events',
            200,
            _page({
              ..._summaryFields,
              'status': 'trang_thai_moi',
              'representative_schedule': _representativeSchedule,
            }, next: next),
          ),
        );

    final page = await repository.discover(
      page: 1,
      query: '  ',
      status: EventStatus.unknown,
    );
    final item = page.items.single;

    expect(page.currentPage, 1);
    expect(page.perPage, 9);
    expect(page.lastPage, 2);
    expect(page.total, 12);
    expect(page.next, next);
    expect(item.status, EventStatus.unknown);
    expect(item.imageUrl, isNull);
    expect(item.cancelledAt, isNull);
    expect(item.representativeSchedule.id, 21);
    expect(item.representativeSchedule.date, '15-12-2026');
    expect(item.representativeSchedule.startTime, '09:30:45');
  });

  test('discovery sends the selected page with the same filters', () async {
    const query = {
      'page': 2,
      'q': 'hội thảo',
      'status': 'da_huy',
      'start_date': '10-12-2026',
      'end_date': '12-12-2026',
    };
    when(() => dio.get<Object?>('/events', queryParameters: query)).thenAnswer(
      (_) async => _response('/events', 200, {
        ..._page({
          ..._summaryFields,
          'status': 'da_huy',
          'cancelled_at': '09-12-2026 08:00:00',
          'representative_schedule': _representativeSchedule,
        }),
        'meta': {'current_page': 2, 'per_page': 9, 'last_page': 2, 'total': 12},
      }),
    );

    final page = await repository.discover(
      page: 2,
      query: ' hội thảo ',
      status: EventStatus.cancelled,
      startDate: '10-12-2026',
      endDate: '12-12-2026',
    );

    expect(page.currentPage, 2);
    expect(page.next, isNull);
    expect(page.items.single.status, EventStatus.cancelled);
    expect(page.items.single.cancelledAt, '09-12-2026 08:00:00');
    // Buổi đại diện do backend chọn có thể nằm ngoài khoảng lọc.
    expect(page.items.single.representativeSchedule.date, '15-12-2026');
    verify(() => dio.get<Object?>('/events', queryParameters: query)).called(1);
  });

  test('my events reads schedules and owner flags from its own page', () async {
    when(
      () => dio.get<Object?>('/me/events', queryParameters: {'page': 2}),
    ).thenAnswer(
      (_) async => _response('/me/events', 200, {
        ..._page({
          ..._summaryFields,
          'schedules': [_schedule],
          'can_edit': false,
          'can_cancel_event': false,
          'can_delete': true,
        }),
        'meta': {'current_page': 2, 'per_page': 9, 'last_page': 2, 'total': 12},
      }),
    );

    final page = await repository.myEvents(page: 2);
    final event = page.items.single;

    expect(page.currentPage, 2);
    expect(page.next, isNull);
    expect(event.id, 12);
    expect(event.imageUrl, isNull);
    expect(event.schedules.single.id, 21);
    expect(event.schedules.single.startTime, '09:30:45');
    expect(event.canEdit, isFalse);
    expect(event.canCancelEvent, isFalse);
    expect(event.canDelete, isTrue);
  });

  test('create posts to the collection and decodes the new event', () async {
    when(() => dio.post<Object?>('/events', data: any(named: 'data')))
        .thenAnswer((_) async => _response('/events', 201, {'data': _detail}));

    final detail = await repository.create(_createInput);

    expect(detail.id, 12);
    expect(detail.schedules.map((schedule) => schedule.id), [21, 22]);
    verify(() => dio.post<Object?>('/events', data: any(named: 'data')))
        .called(1);
  });

  test('create preserves validation field paths and does not retry', () async {
    final response = _response('/events', 422, {
      'code': 'VALIDATION_FAILED',
      'message': 'Dữ liệu không hợp lệ.',
      'errors': {
        'schedules.0.capacity': ['Sức chứa phải từ 1 đến 1.000.'],
      },
    });
    when(() => dio.post<Object?>('/events', data: any(named: 'data')))
        .thenThrow(
          DioException.badResponse(
            requestOptions: response.requestOptions,
            statusCode: 422,
            response: response,
          ),
        );

    await expectLater(
      repository.create(_createInput),
      throwsA(
        isA<ApiException>()
            .having((error) => error.code, 'code', 'VALIDATION_FAILED')
            .having((error) => error.fieldErrors, 'fieldErrors', {
              'schedules.0.capacity': ['Sức chứa phải từ 1 đến 1.000.'],
            }),
      ),
    );
    verify(() => dio.post<Object?>('/events', data: any(named: 'data')))
        .called(1);
  });

  test('update uses PATCH for JSON and reads the new version', () async {
    const patch = {'version': 3, 'description': 'Thay đổi lịch báo cáo.'};
    when(() => dio.patch<Object?>('/events/12', data: patch)).thenAnswer(
      (_) async => _response('/events/12', 200, {
        'data': {..._detail, 'version': 4, 'description': patch['description']},
      }),
    );

    final detail = await repository.update(
      12,
      const UpdateEventInput(version: 3, description: 'Thay đổi lịch báo cáo.'),
    );

    expect(detail.version, 4);
    expect(detail.description, patch['description']);
    verify(() => dio.patch<Object?>('/events/12', data: patch)).called(1);
  });

  test('update with a new cover sends POST to the event endpoint', () async {
    when(
      () => dio.post<Object?>('/events/12', data: any(named: 'data')),
    ).thenAnswer((_) async => _response('/events/12', 200, {'data': _detail}));

    await repository.update(
      12,
      UpdateEventInput(
        version: 2,
        cover: EventImage(
          bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]),
          filename: 'anh-moi.jpg',
          mimeType: 'image/jpeg',
        ),
      ),
    );

    final body =
        verify(
              () => dio.post<Object?>(
                '/events/12',
                data: captureAny(named: 'data'),
              ),
            ).captured.single
            as FormData;
    expect(Map.fromEntries(body.fields), {'_method': 'PATCH', 'version': '2'});
    expect(body.files.single.key, 'image');
  });

  test('cancel sends only the event cancellation status', () async {
    const patch = {'status': 'da_huy'};
    when(() => dio.patch<Object?>('/events/12', data: patch)).thenAnswer(
      (_) async => _response('/events/12', 200, {
        'data': {
          ..._detail,
          'status': 'da_huy',
          'can_edit': false,
          'can_cancel_event': false,
        },
      }),
    );

    final detail = await repository.cancel(12);

    expect(detail.status, EventStatus.cancelled);
    expect(detail.canCancelEvent, isFalse);
    verify(() => dio.patch<Object?>('/events/12', data: patch)).called(1);
  });

  test('delete sends no body and accepts data null', () async {
    when(() => dio.delete<Object?>('/events/12'))
        .thenAnswer((_) async => _response('/events/12', 200, {'data': null}));

    await repository.delete(12);

    verify(() => dio.delete<Object?>('/events/12')).called(1);
  });

  test(
    'detail keeps the full schedules, registration and server flags',
    () async {
      when(() => dio.get<Object?>('/events/12')).thenAnswer(
        (_) async => _response('/events/12', 200, {'data': _detail}),
      );

      final detail = await repository.detail(12);
      final schedules = detail.schedules;

      expect(detail.id, 12);
      expect(detail.creator.email, 'an@example.test');
      expect(detail.creator.avatarUrl, isNull);
      expect(detail.version, 3);
      expect(detail.canEdit, isTrue);
      expect(detail.canCancelEvent, isTrue);
      expect(detail.canDelete, isFalse);
      expect(schedules.map((schedule) => schedule.id), [21, 22]);
      expect(schedules.first.googlePlaceId, isNull);
      expect(schedules.last.googlePlaceId, 'place-room-b');
      expect(schedules.first.myRegistration, isNull);
      expect(schedules.first.registeredCount, 5);
      expect(schedules.first.remainingSlots, 15);
      expect(schedules.first.canRegister, isTrue);
      expect(schedules.first.canCancelRegistration, isFalse);
      expect(schedules.last.status, ScheduleStatus.unknown);
      expect(schedules.last.canRegister, isFalse);
      expect(schedules.last.myRegistration?.id, 80);
      expect(schedules.last.myRegistration?.scheduleId, 22);
      expect(
        schedules.last.myRegistration?.status,
        RegistrationStatus.cancelled,
      );
      expect(schedules.last.myRegistration?.cancelledAt, '07-12-2026 10:10:00');
    },
  );

  test('an invalid calendar date goes through the API error state', () async {
    when(() => dio.get<Object?>('/events/12')).thenAnswer(
      (_) async => _response('/events/12', 200, {
        'data': {
          ..._detail,
          'schedules': [
            {..._schedule, 'date': '31-02-2026'},
          ],
        },
      }),
    );

    await expectLater(
      repository.detail(12),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'INVALID_RESPONSE',
        ),
      ),
    );
  });

  test('a list item cannot use the full detail shape as its summary', () async {
    when(() => dio.get<Object?>('/events', queryParameters: {'page': 1}))
        .thenAnswer((_) async => _response('/events', 200, _page(_detail)));

    await expectLater(
      repository.discover(page: 1),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'INVALID_RESPONSE',
        ),
      ),
    );
  });

  test('detail maps a server 404 without inventing a model', () async {
    final response = _response('/events/12', 404, {
      'code': 'NOT_FOUND',
      'message': 'Không tìm thấy sự kiện.',
    });
    when(() => dio.get<Object?>('/events/12')).thenThrow(
      DioException.badResponse(
        requestOptions: response.requestOptions,
        statusCode: 404,
        response: response,
      ),
    );

    await expectLater(
      repository.detail(12),
      throwsA(
        isA<ApiException>()
            .having((error) => error.httpStatus, 'httpStatus', 404)
            .having((error) => error.code, 'code', 'NOT_FOUND'),
      ),
    );
  });
}
