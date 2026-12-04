import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/events/data/event_request_builder.dart';
import 'package:mobile/features/events/data/models/create_event_input.dart';
import 'package:mobile/features/events/data/models/event_image.dart';
import 'package:mobile/features/events/data/models/update_event_input.dart';

const _schedules = [
  CreateScheduleInput(
    date: '20-12-2026',
    startTime: '09:30:00',
    endTime: '11:15:00',
    location: 'Hội trường A',
    googlePlaceId: 'place-a',
    capacity: 20,
  ),
  CreateScheduleInput(
    date: '19-12-2026',
    startTime: '11:00:00',
    endTime: '12:45:00',
    location: 'Phòng B',
    capacity: 15,
  ),
];

const _schedulePayload = [
  {
    'date': '20-12-2026',
    'start_time': '09:30:00',
    'end_time': '11:15:00',
    'location': 'Hội trường A',
    'google_place_id': 'place-a',
    'capacity': 20,
  },
  {
    'date': '19-12-2026',
    'start_time': '11:00:00',
    'end_time': '12:45:00',
    'location': 'Phòng B',
    'capacity': 15,
  },
];

const _updateSchedules = [
  UpdateScheduleInput(
    id: 21,
    clearGooglePlace: true,
    values: CreateScheduleInput(
      date: '20-12-2026',
      startTime: '09:30:45',
      endTime: '11:15:18',
      location: 'Hội trường A',
      capacity: 20,
    ),
  ),
  UpdateScheduleInput(
    values: CreateScheduleInput(
      date: '19-12-2026',
      startTime: '11:00:00',
      endTime: '12:45:00',
      location: 'Phòng B',
      capacity: 15,
    ),
  ),
];

final _updateSchedulePayload = [
  {
    ..._schedulePayload.first,
    'id': 21,
    'start_time': '09:30:45',
    'end_time': '11:15:18',
    'google_place_id': null,
  },
  _schedulePayload.last,
];

void main() {
  test('create without a cover sends a JSON schedule array in form order', () {
    final body = buildCreateEventBody(
      const CreateEventInput(
        title: 'Hội thảo EventHub',
        description: 'Học theo nhóm.',
        schedules: _schedules,
      ),
    );

    expect(body, {
      'title': 'Hội thảo EventHub',
      'description': 'Học theo nhóm.',
      'schedules': _schedulePayload,
    });
  });

  test('create with a cover sends a file and one JSON text field', () async {
    final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF]);
    final body = buildCreateEventBody(
      CreateEventInput(
        title: 'Hội thảo EventHub',
        description: 'Học theo nhóm.',
        schedules: _schedules,
        cover: EventImage(
          bytes: bytes,
          filename: 'anh-bia.jpg',
          mimeType: 'image/jpeg',
        ),
      ),
    ) as FormData;

    expect(body.fields.map((entry) => entry.key), [
      'title',
      'description',
      'schedules',
    ]);
    final fields = Map.fromEntries(body.fields);
    expect(fields['title'], 'Hội thảo EventHub');
    expect(fields['description'], 'Học theo nhóm.');
    expect(jsonDecode(fields['schedules']!), _schedulePayload);

    final image = body.files.single;
    expect(image.key, 'image');
    expect(image.value.filename, 'anh-bia.jpg');
    expect(image.value.contentType.toString(), 'image/jpeg');
    expect(image.value.length, bytes.length);
    expect(
      await image.value.finalize().expand((chunk) => chunk).toList(),
      bytes,
    );
  });

  test('update sends only the changed fields alongside version', () {
    expect(
      buildUpdateEventBody(
        const UpdateEventInput(version: 3, title: 'Tên mới'),
      ),
      {'version': 3, 'title': 'Tên mới'},
    );
    expect(
      buildUpdateEventBody(
        const UpdateEventInput(version: 3, removeImage: true),
      ),
      {'version': 3, 'remove_image': true},
    );
  });

  test('JSON update keeps existing schedule ID and seconds in form order', () {
    expect(
      buildUpdateEventBody(
        const UpdateEventInput(version: 3, schedules: _updateSchedules),
      ),
      {'version': 3, 'schedules': _updateSchedulePayload},
    );
  });

  test('multipart update includes method override and one schedule field', () {
    final body = buildUpdateEventBody(
      UpdateEventInput(
        version: 4,
        description: 'Mô tả mới',
        schedules: _updateSchedules,
        cover: EventImage(
          bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF]),
          filename: 'anh-moi.jpg',
          mimeType: 'image/jpeg',
        ),
      ),
    ) as FormData;

    expect(body.fields.map((entry) => entry.key), [
      'version',
      'description',
      '_method',
      'schedules',
    ]);
    final fields = Map.fromEntries(body.fields);
    expect(fields['version'], '4');
    expect(fields['description'], 'Mô tả mới');
    expect(fields['_method'], 'PATCH');
    expect(jsonDecode(fields['schedules']!), _updateSchedulePayload);
    final image = body.files.single;
    expect(image.key, 'image');
    expect(image.value.filename, 'anh-moi.jpg');
    expect(image.value.contentType.toString(), 'image/jpeg');
  });
}
