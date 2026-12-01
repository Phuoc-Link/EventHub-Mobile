import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/constants/api_endpoints.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/dio_client.dart';
import 'package:mobile/core/storage/token_storage.dart';

void main() {
  late Dio dio;
  late _MemoryTokenStorage tokens;
  late _RecordingAdapter adapter;
  late List<String?> rejectedTokens;

  setUp(() {
    tokens = _MemoryTokenStorage();
    rejectedTokens = [];
    adapter = _RecordingAdapter();
    dio = createDio(
      config: AppConfig.fromBaseUrl('https://eventhub.example.com'),
      tokens: tokens,
      onUnauthorized: (requestToken) async => rejectedTokens.add(requestToken),
    )..httpClientAdapter = adapter;
  });

  tearDown(() => dio.close());

  test(
    'applies base URL, Accept, timeouts, and Bearer to a protected request',
    () async {
      await tokens.write('test-token');

      await dio.get<Object?>(ApiEndpoints.me);

      final request = adapter.requests.single;
      expect(request.uri.toString(), 'https://eventhub.example.com/api/v1/me');
      expect(request.headers[Headers.acceptHeader], Headers.jsonContentType);
      expect(request.headers['Authorization'], 'Bearer test-token');
      expect(request.connectTimeout, const Duration(seconds: 15));
      expect(request.sendTimeout, const Duration(seconds: 15));
      expect(request.receiveTimeout, const Duration(seconds: 15));
      expect(request.followRedirects, isFalse);
    },
  );

  test(
    'allows longer time for sending and receiving an image upload',
    () async {
      await tokens.write('test-token');
      await dio.post<Object?>(
        ApiEndpoints.me,
        data: FormData.fromMap({
          'avatar': MultipartFile.fromBytes([1, 2], filename: 'avatar.png'),
        }),
      );

      final request = adapter.requests.single;
      expect(request.connectTimeout, const Duration(seconds: 15));
      expect(request.sendTimeout, const Duration(seconds: 60));
      expect(request.receiveTimeout, const Duration(seconds: 60));
    },
  );

  test(
    'rejects protected requests without a token before the HTTP adapter',
    () async {
      final error = await _failure(dio.get<Object?>(ApiEndpoints.me));

      expect(
        error,
        isA<ApiException>().having(
          (error) => error.httpStatus,
          'httpStatus',
          401,
        ),
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test('does not send credentials to an unrelated absolute URL', () async {
    await tokens.write('test-token');
    await _failure(dio.get<Object?>('https://other.example/api/v1/me'));

    expect(adapter.requests, isEmpty);
  });

  test('a protected 401 reports the exact rejected token', () async {
    await tokens.write('expired-token');
    adapter.reply = _json(401, {
      'code': 'UNAUTHENTICATED',
      'message': 'Vui lòng đăng nhập.',
    });

    final error = await _failure(dio.get<Object?>(ApiEndpoints.me));

    expect(
      error,
      isA<ApiException>().having(
        (error) => error.message,
        'message',
        AppStrings.sessionExpired,
      ),
    );
    expect(rejectedTokens, ['expired-token']);
  });

  test(
    'a login 401 does not attach credentials or reset the session',
    () async {
      await tokens.write('old-token');
      adapter.reply = _json(401, {'code': 'UNAUTHENTICATED'});

      await _failure(dio.post<Object?>(ApiEndpoints.login));

      expect(adapter.requests.single.headers['Authorization'], isNull);
      expect(rejectedTokens, isEmpty);
    },
  );

  test('parses a validation error using literal field names', () async {
    adapter.reply = _json(422, {
      'code': 'VALIDATION_FAILED',
      'message': 'Dữ liệu gửi lên không hợp lệ.',
      'errors': {
        'schedules.0.capacity': ['Sức chứa phải là số nguyên.'],
        'email': ['Email đã tồn tại.'],
      },
    });

    final error = await _failure(dio.post<Object?>(ApiEndpoints.register));

    expect(
      error,
      isA<ApiException>()
          .having((error) => error.code, 'code', 'VALIDATION_FAILED')
          .having((error) => error.fieldErrors, 'fieldErrors', {
            'schedules.0.capacity': ['Sức chứa phải là số nguyên.'],
            'email': ['Email đã tồn tại.'],
          }),
    );
  });

  test('reports plain HTML status 413 and Retry-After seconds', () async {
    adapter.reply = ResponseBody.fromString(
      '<html><body>Too large</body></html>',
      413,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
    final tooLarge = await _failure(dio.post<Object?>(ApiEndpoints.register));
    expect(
      tooLarge,
      isA<ApiException>()
          .having((error) => error.code, 'code', 'PAYLOAD_TOO_LARGE')
          .having((error) => error.message, 'message', AppStrings.fileTooLarge),
    );

    adapter.reply = _json(
      429,
      {'code': 'TOO_MANY_REQUESTS'},
      headers: {
        'retry-after': ['7'],
      },
    );
    final throttled = await _failure(dio.post<Object?>(ApiEndpoints.login));
    expect(
      throttled,
      isA<ApiException>()
          .having((error) => error.retryAfter, 'retryAfter', 7)
          .having(
            (error) => error.message,
            'message',
            AppStrings.retryAfter(7),
          ),
    );
  });

  test('maps connection timeouts to an actionable network error', () async {
    adapter.failure = DioExceptionType.connectionTimeout;

    final error = await _failure(dio.post<Object?>(ApiEndpoints.login));

    expect(
      error,
      isA<NetworkException>().having(
        (error) => error.message,
        'message',
        AppStrings.networkUnavailable,
      ),
    );
  });
}

Future<Exception> _failure(Future<Response<Object?>> request) async {
  try {
    await request;
  } on DioException catch (error) {
    return mapDioException(error);
  }
  throw StateError('Expected the mocked request to fail.');
}

ResponseBody _json(
  int status,
  Map<String, Object?> body, {
  Map<String, List<String>> headers = const {},
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...headers,
    },
  );
}

final class _MemoryTokenStorage extends TokenStorage {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async {
    _token = token;
  }

  @override
  Future<void> clear() async {
    _token = null;
  }
}

final class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  ResponseBody? reply;
  DioExceptionType? failure;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await requestStream?.drain<void>();
    final type = failure;
    if (type != null) {
      throw DioException(requestOptions: options, type: type);
    }
    return reply ?? _json(200, {'data': null});
  }

  @override
  void close({bool force = false}) {}
}
