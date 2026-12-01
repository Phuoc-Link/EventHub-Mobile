import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import '../constants/app_strings.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._apiUri,
    required this._tokens,
    required this._onUnauthorized,
  });

  static const _authorization = 'Authorization';
  static const _bearer = 'Bearer ';

  final Uri _apiUri;
  final TokenStorage _tokens;
  final Future<void> Function(String? requestToken) _onUnauthorized;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final uri = options.uri;
    // Chỉ gắn token vào đúng API đã cấu hình, nhất là với URL tuyệt đối.
    if (uri.scheme != _apiUri.scheme ||
        uri.host != _apiUri.host ||
        uri.port != _apiUri.port ||
        !uri.path.startsWith('${_apiUri.path}/') ||
        uri.userInfo.isNotEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ApiException(
            httpStatus: 0,
            code: 'HTTP_ERROR',
            message: AppStrings.unexpectedError,
          ),
        ),
      );
      return;
    }

    options.headers.removeWhere(
      (name, _) => name.toLowerCase() == _authorization.toLowerCase(),
    );
    if (_isPublic(uri)) {
      handler.next(options);
      return;
    }

    final String? token;
    try {
      token = await _tokens.read();
    } catch (_) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ApiException(
            httpStatus: 0,
            code: 'HTTP_ERROR',
            message: AppStrings.unexpectedError,
          ),
        ),
      );
      return;
    }

    if (token == null || token.isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ApiException(
            httpStatus: 401,
            code: 'UNAUTHENTICATED',
            message: AppStrings.sessionExpired,
          ),
        ),
      );
      return;
    }

    options.headers[_authorization] = '$_bearer$token';
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    if (err.response?.statusCode == 401 && !_isPublic(request.uri)) {
      final header = request.headers[_authorization];
      final token = header is String && header.startsWith(_bearer)
          ? header.substring(_bearer.length)
          : null;
      // Chuyển token của yêu cầu lỗi để tránh xóa phiên mới vì phản hồi đến muộn.
      try {
        await _onUnauthorized(token);
      } catch (_) {
        // Vẫn chuyển lỗi 401 cho lớp gọi khi thao tác dọn phiên thất bại.
      }
    }
    final mapped = mapDioException(err);
    handler.next(err.copyWith(error: mapped, message: mapped.toString()));
  }

  bool _isPublic(Uri uri) {
    return uri.path == '${_apiUri.path}${ApiEndpoints.login}' ||
        uri.path == '${_apiUri.path}${ApiEndpoints.register}';
  }
}
