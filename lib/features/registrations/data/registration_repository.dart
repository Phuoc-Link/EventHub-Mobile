import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/pagination/page_result.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import 'models/participant_model.dart';
import 'models/registered_event.dart';
import 'models/registration_model.dart';

final registrationRepositoryProvider = Provider<RegistrationRepository>((ref) {
  return RegistrationRepository(ref.watch(dioProvider));
});

class RegistrationRepository {
  const RegistrationRepository(this._dio);

  final Dio _dio;

  Future<RegistrationModel> register(int scheduleId) => _request(
    () => _dio.post<Object?>(ApiEndpoints.scheduleRegistration(scheduleId)),
    _decodeRegistration,
  );

  Future<RegistrationModel> cancel(int scheduleId) => _request(
    () => _dio.patch<Object?>(
      ApiEndpoints.scheduleRegistration(scheduleId),
      data: {'status': RegistrationStatus.cancelled.apiValue},
    ),
    _decodeRegistration,
  );

  Future<PageResult<RegisteredEvent>> mine({required int page}) => _request(
    () => _dio.get<Object?>(
      ApiEndpoints.myRegistrations,
      queryParameters: {'page': page},
    ),
    (json) =>
        PageResult<RegisteredEvent>.fromJson(json, RegisteredEvent.fromJson),
  );

  Future<PageResult<ParticipantModel>> participants(
    int scheduleId, {
    required int page,
  }) => _request(
    () => _dio.get<Object?>(
      ApiEndpoints.scheduleParticipants(scheduleId),
      queryParameters: {'page': page},
    ),
    (json) =>
        PageResult<ParticipantModel>.fromJson(json, ParticipantModel.fromJson),
  );

  RegistrationModel _decodeRegistration(Map<String, dynamic> json) {
    if (json case {'data': final Map<String, dynamic> data}) {
      return RegistrationModel.fromJson(data);
    }
    throw const FormatException('Missing registration data.');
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
      throw ApiException(
        httpStatus: response.statusCode ?? 0,
        code: 'INVALID_RESPONSE',
        message: AppStrings.unexpectedError,
      );
    }
  }
}
