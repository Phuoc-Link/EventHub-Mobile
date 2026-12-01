import 'dart:convert';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

Dio createDio({
  required AppConfig config,
  required TokenStorage tokens,
  required Future<void> Function(String? requestToken) onUnauthorized,
}) {
  const defaultTimeout = Duration(seconds: 15);
  const uploadTimeout = Duration(seconds: 60);

  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      headers: {Headers.acceptHeader: Headers.jsonContentType},
      connectTimeout: defaultTimeout,
      sendTimeout: defaultTimeout,
      receiveTimeout: defaultTimeout,
      // Không chuyển tiếp yêu cầu chứa token sang một địa chỉ khác.
      followRedirects: false,
    ),
  );
  dio.transformer = SyncTransformer(
    jsonDecodeCallback: (text) {
      try {
        return jsonDecode(text);
      } on FormatException {
        // Giữ mã HTTP khi máy chủ gửi nội dung lỗi không đúng kiểu JSON.
        return text;
      }
    },
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final data = options.data;
        if (data is FormData && data.files.isNotEmpty) {
          options.sendTimeout = uploadTimeout;
          options.receiveTimeout = uploadTimeout;
        }
        handler.next(options);
      },
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      apiUri: config.apiUri,
      tokens: tokens,
      onUnauthorized: onUnauthorized,
    ),
  );
  return dio;
}
