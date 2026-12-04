import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/pagination/page_result.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'notification_item.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(dioProvider));
});

class NotificationRepository {
  const NotificationRepository(this._dio);

  final Dio _dio;

  Future<PageResult<NotificationItem>> list({required int page}) => _request(
    () => _dio.get<Object?>(
      ApiEndpoints.notifications,
      queryParameters: {'page': page},
    ),
    (json) =>
        PageResult<NotificationItem>.fromJson(json, NotificationItem.fromJson),
  );

  Future<int> unreadCount() => _request(
    () => _dio.get<Object?>(ApiEndpoints.notificationUnreadCount),
    _decodeCount,
  );

  Future<int> markAllRead() => _request(
    () => _dio.patch<Object?>(ApiEndpoints.notificationsReadAll),
    _decodeCount,
  );

  Future<NotificationItem> markRead(int id) => _request(
    () => _dio.patch<Object?>(ApiEndpoints.notificationRead(id)),
    (json) {
      if (json case {'data': final Map<String, dynamic> data}) {
        return NotificationItem.fromJson(data);
      }
      throw const FormatException('Missing notification.');
    },
  );

  int _decodeCount(Map<String, dynamic> json) {
    if (json case {'data': {'unread_count': final int count}} when count >= 0) {
      return count;
    }
    throw const FormatException('Invalid unread count.');
  }

  Future<T> _request<T>(
    Future<Response<Object?>> Function() request,
    T Function(Map<String, dynamic>) decode,
  ) async {
    final Response<Object?> response;
    try {
      response = await request();
    } on DioException catch (error) {
      throw mapDioException(error);
    }

    try {
      final body = response.data;
      if (body is Map<String, dynamic>) return decode(body);
      throw const FormatException('Invalid notification response.');
    } on FormatException {
      throw ApiException(
        httpStatus: response.statusCode ?? 0,
        code: 'INVALID_RESPONSE',
        message: AppStrings.unexpectedError,
      );
    }
  }
}
