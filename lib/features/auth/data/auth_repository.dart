import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_exception.dart';
import 'models/login_result.dart';
import 'models/user_model.dart';

class AuthRepository {
  const AuthRepository(this._dio);

  final Dio _dio;

  Future<LoginResult> login({
    required String email,
    required String password,
  }) => _read(
    () => _dio.post<Object?>(
      ApiEndpoints.login,
      data: {'email': email, 'password': password},
    ),
    LoginResult.fromJson,
  );

  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) => _read(
    () => _dio.post<Object?>(
      ApiEndpoints.register,
      data: {
        'full_name': fullName,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    ),
    UserModel.fromJson,
  );

  Future<UserModel> me() =>
      _read(() => _dio.get<Object?>(ApiEndpoints.me), UserModel.fromJson);

  Future<void> logout() async {
    try {
      await _dio.post<Object?>(ApiEndpoints.logout);
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  Future<T> _read<T>(
    Future<Response<Object?>> Function() request,
    T Function(Map<String, dynamic> json) decode,
  ) async {
    final Response<Object?> response;
    try {
      response = await request();
    } on DioException catch (error) {
      throw mapDioException(error);
    }

    final body = response.data;
    try {
      if (body case {'data': final Map<String, dynamic> data}) {
        return decode(data);
      }
      throw const FormatException('Missing account data.');
    } on FormatException {
      // Đưa phản hồi sai cấu trúc về cùng luồng báo lỗi của biểu mẫu.
      throw ApiException(
        httpStatus: response.statusCode ?? 0,
        code: 'INVALID_RESPONSE',
        message: AppStrings.invalidAuthResponse,
      );
    }
  }
}
