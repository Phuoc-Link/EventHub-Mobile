import 'dart:convert';

import 'package:dio/dio.dart';

import 'models/create_event_input.dart';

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
    'image': MultipartFile.fromBytes(
      cover.bytes,
      filename: cover.filename,
      contentType: DioMediaType.parse(cover.mimeType),
    ),
  });
}
