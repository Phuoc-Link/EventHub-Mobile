import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/app_strings.dart';

final class ApiException implements Exception {
  const ApiException({
    required this.httpStatus,
    required this.code,
    required this.message,
    this.fieldErrors = const {},
    this.retryAfter,
  });

  final int httpStatus;
  int get status => httpStatus;
  final String code;
  final String message;
  final Map<String, List<String>> fieldErrors;
  final int? retryAfter;

  @override
  String toString() => message;
}

final class NetworkException implements Exception {
  const NetworkException({this.message = AppStrings.networkUnavailable});

  final String message;

  @override
  String toString() => message;
}

Exception mapDioException(DioException error) {
  final mapped = error.error;
  if (mapped is ApiException) {
    return mapped;
  }
  if (mapped is NetworkException) {
    return mapped;
  }

  final response = error.response;
  final status = response?.statusCode;
  if (response != null && status != null) {
    final body = _responseObject(response.data);
    final code = status == 413
        ? 'PAYLOAD_TOO_LARGE'
        : _nonEmptyText(body?['code']) ?? _defaultCode(status);
    final retryHeader = response.headers['retry-after']?.firstOrNull;
    final retrySeconds = int.tryParse(retryHeader?.trim() ?? '');
    final retryAfter =
        status == 429 && retrySeconds != null && retrySeconds >= 0
        ? retrySeconds
        : null;

    return ApiException(
      httpStatus: status,
      code: code,
      message: switch ((status, code)) {
        (401, _) => AppStrings.sessionExpired,
        (413, _) => AppStrings.fileTooLarge,
        (422, 'INVALID_CREDENTIALS') => AppStrings.invalidCredentials,
        (429, _) =>
          retryAfter == null
              ? AppStrings.retryLater
              : AppStrings.retryAfter(retryAfter),
        (>= 500, _) => AppStrings.unexpectedError,
        _ => _nonEmptyText(body?['message']) ?? AppStrings.unexpectedError,
      },
      fieldErrors: _fieldErrors(body?['errors']),
      retryAfter: retryAfter,
    );
  }

  return switch (error.type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.badCertificate => const NetworkException(),
    _ => const ApiException(
      httpStatus: 0,
      code: 'HTTP_ERROR',
      message: AppStrings.unexpectedError,
    ),
  };
}

Map<Object?, Object?>? _responseObject(Object? value) {
  if (value is String) {
    // Máy chủ HTTP có thể trả HTML hoặc văn bản, ví dụ khi từ chối tệp lớn.
    try {
      value = jsonDecode(value);
    } on FormatException {
      return null;
    }
  }
  return value is Map<Object?, Object?> ? value : null;
}

String? _nonEmptyText(Object? value) {
  return value is String && value.trim().isNotEmpty ? value : null;
}

Map<String, List<String>> _fieldErrors(Object? value) {
  if (value is! Map<Object?, Object?>) {
    return const {};
  }

  final fields = <String, List<String>>{};
  for (final MapEntry(key: key, value: errors) in value.entries) {
    if (key is String && errors is List) {
      final messages = errors.whereType<String>().toList(growable: false);
      if (messages.isNotEmpty) {
        fields[key] = List.unmodifiable(messages);
      }
    }
  }
  return Map.unmodifiable(fields);
}

String _defaultCode(int status) => switch (status) {
  400 => 'BAD_REQUEST',
  401 => 'UNAUTHENTICATED',
  403 => 'FORBIDDEN',
  404 => 'NOT_FOUND',
  405 => 'METHOD_NOT_ALLOWED',
  422 => 'VALIDATION_FAILED',
  429 => 'TOO_MANY_REQUESTS',
  >= 500 => 'INTERNAL_ERROR',
  _ => 'HTTP_ERROR',
};
