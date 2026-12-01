import 'dart:convert';

import 'package:dio/dio.dart';

import 'models/create_event_input.dart';
import 'models/event_image.dart';
import 'models/update_event_input.dart';

Object buildCreateEventBody(CreateEventInput input) {
  // Giữ thứ tự của form để chỉ số trong lỗi của API trỏ đúng buổi.
  final schedules = [for (final schedule in input.schedules) schedule.toJson()];
  final cover = input.cover;
  if (cover == null) {
    return {
      'title': input.title,
      'description': input.description,
      'schedules': schedules,
    };
  }

  return FormData.fromMap({
    'title': input.title,
    'description': input.description,
    // Backend đợi một trường văn bản chứa mảng JSON của toàn bộ lịch.
    'schedules': jsonEncode(schedules),
    'image': _imagePart(cover),
  });
}

Object buildUpdateEventBody(UpdateEventInput input) {
  final cover = input.cover;
  if (cover != null && input.removeImage) {
    throw ArgumentError('Choose either replacing or removing the cover.');
  }

  final schedules = input.schedules
      ?.map((schedule) => schedule.toJson())
      .toList();
  final fields = <String, Object>{
    'version': input.version,
    'title': ?input.title,
    'description': ?input.description,
  };
  if (cover == null) {
    return {
      ...fields,
      'schedules': ?schedules,
      if (input.removeImage) 'remove_image': true,
    };
  }

  // PHP đọc file qua POST. Laravel nhận _method để xử lý như một PATCH.
  return FormData.fromMap({
    ...fields,
    '_method': 'PATCH',
    if (schedules != null) 'schedules': jsonEncode(schedules),
    'image': _imagePart(cover),
  });
}

MultipartFile _imagePart(EventImage cover) => MultipartFile.fromBytes(
  cover.bytes,
  filename: cover.filename,
  contentType: DioMediaType.parse(cover.mimeType),
);
