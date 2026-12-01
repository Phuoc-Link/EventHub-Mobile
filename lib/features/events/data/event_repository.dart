import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/pagination/page_result.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'models/event_detail.dart';
import 'models/event_summary.dart';

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepository(ref.watch(dioProvider));
});

class EventRepository {
  const EventRepository(this._dio);

  final Dio _dio;

  Future<PageResult<EventSummary>> discover({
    required int page,
    String? query,
    EventStatus? status,
    String? startDate,
    String? endDate,
  }) {
    final term = query?.trim();
    return _read(
      () => _dio.get<Object?>(
        ApiEndpoints.events,
        queryParameters: {
          'page': page,
          if (term != null && term.isNotEmpty) 'q': term,
          'status': ?status?.apiValue,
          'start_date': ?startDate,
          'end_date': ?endDate,
        },
      ),
      (json) => PageResult<EventSummary>.fromJson(json, EventSummary.fromJson),
    );
  }

  Future<EventDetail> detail(int id) =>
      _read(() => _dio.get<Object?>(ApiEndpoints.event(id)), (json) {
        if (json case {'data': final Map<String, dynamic> data}) {
          return EventDetail.fromJson(data);
        }
        throw const FormatException('Missing event detail.');
      });

  Future<T> _read<T>(
    Future<Response<Object?>> Function() request,
    T Function(Map<String, dynamic>) decode,
  ) async {
    final Response<Object?> response;
    try {
      response = await request();
    } on DioException catch (error) {
      throw mapDioException(error);
    }

    final body = response.data;
    try {
      if (body is Map<String, dynamic>) return decode(body);
      throw const FormatException('Invalid response envelope.');
    } on FormatException {
      // Cho màn hình báo lỗi và thử lại khi cấu trúc khác hợp đồng.
      throw ApiException(
        httpStatus: response.statusCode ?? 0,
        code: 'INVALID_RESPONSE',
        message: AppStrings.unexpectedError,
      );
    }
  }
}
