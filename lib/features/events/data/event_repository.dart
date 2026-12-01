import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/pagination/page_result.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'event_request_builder.dart';
import 'models/create_event_input.dart';
import 'models/event_detail.dart';
import 'models/event_summary.dart';
import 'models/my_event_summary.dart';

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
    return _request(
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

  Future<PageResult<MyEventSummary>> myEvents({required int page}) => _request(
    () => _dio.get<Object?>(
      ApiEndpoints.myEvents,
      queryParameters: {'page': page},
    ),
    (json) =>
        PageResult<MyEventSummary>.fromJson(json, MyEventSummary.fromJson),
  );

  Future<EventDetail> detail(int id) =>
      _request(() => _dio.get<Object?>(ApiEndpoints.event(id)), _decodeDetail);

  Future<EventDetail> create(CreateEventInput input) => _request(
    () => _dio.post<Object?>(
      ApiEndpoints.events,
      data: buildCreateEventBody(input),
    ),
    _decodeDetail,
  );

  EventDetail _decodeDetail(Map<String, dynamic> json) {
    if (json case {'data': final Map<String, dynamic> data}) {
      return EventDetail.fromJson(data);
    }
    throw const FormatException('Missing event detail.');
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

    final body = response.data;
    try {
      if (body is Map<String, dynamic>) return decode(body);
      throw const FormatException('Invalid response envelope.');
    } on FormatException {
      // Giữ mã HTTP để form nhận ra phản hồi thành công nhưng không đọc được.
      throw ApiException(
        httpStatus: response.statusCode ?? 0,
        code: 'INVALID_RESPONSE',
        message: AppStrings.unexpectedError,
      );
    }
  }
}
