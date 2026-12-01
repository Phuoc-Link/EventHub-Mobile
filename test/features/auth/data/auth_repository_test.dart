import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

const _profile = {
  'id': 7,
  'full_name': 'Nguyễn An',
  'email': 'an@example.test',
  'role': 'user',
  'avatar_url': null,
  'address': null,
  'unknown_field': true,
};

Response<Object?> _response(String path, int status, Object? json) => Response(
  requestOptions: RequestOptions(path: path),
  statusCode: status,
  data: json,
);

void main() {
  late _MockDio dio;
  late AuthRepository repository;

  setUp(() {
    dio = _MockDio();
    repository = AuthRepository(dio);
  });

  test('login reads the token, expiry and user from data', () async {
    when(
      () => dio.post<Object?>(
        '/login',
        data: {'email': 'an@example.test', 'password': 'long-test-password'},
      ),
    ).thenAnswer(
      (_) async => _response('/login', 200, {
        'data': {
          'token': 'example-token',
          'token_type': 'Bearer',
          'expires_at': '01-01-2027 10:20:30',
          'user': {
            ..._profile,
            'avatar_url': 'https://example.test/avatar.png',
          },
        },
      }),
    );

    final result = await repository.login(
      email: 'an@example.test',
      password: 'long-test-password',
    );

    expect(result.token, 'example-token');
    expect(result.tokenType, 'Bearer');
    expect(result.expiresAt, '01-01-2027 10:20:30');
    expect(result.user.id, 7);
    expect(result.user.avatarUrl, 'https://example.test/avatar.png');
  });

  test(
    'register returns the normalized user; me permits nullable fields',
    () async {
      const submitted = {
        'full_name': 'Nguyễn An',
        'email': 'An@example.test',
        'password': 'long-test-password',
        'password_confirmation': 'long-test-password',
      };
      when(() => dio.post<Object?>('/register', data: submitted)).thenAnswer(
        (_) async => _response('/register', 201, {'data': _profile}),
      );
      when(() => dio.get<Object?>('/me'))
          .thenAnswer((_) async => _response('/me', 200, {'data': _profile}));

      final registered = await repository.register(
        fullName: 'Nguyễn An',
        email: 'An@example.test',
        password: 'long-test-password',
        passwordConfirmation: 'long-test-password',
      );
      final current = await repository.me();

      expect(registered.email, 'an@example.test');
      expect(registered.fullName, 'Nguyễn An');
      expect(current.id, registered.id);
      expect(current.role, 'user');
      expect(current.avatarUrl, isNull);
      expect(current.address, isNull);
    },
  );

  test('logout uses POST without a payload', () async {
    when(() => dio.post<Object?>('/logout'))
        .thenAnswer((_) async => _response('/logout', 200, {'data': null}));

    await repository.logout();

    verify(() => dio.post<Object?>('/logout')).called(1);
  });

  test('maps an HTTP error and preserves the backend field names', () async {
    final response = _response('/login', 422, {
      'code': 'VALIDATION_FAILED',
      'message': 'Dữ liệu gửi lên không hợp lệ.',
      'errors': {
        'email': ['Email không hợp lệ.'],
      },
    });
    when(() => dio.post<Object?>('/login', data: any(named: 'data'))).thenThrow(
      DioException.badResponse(
        requestOptions: response.requestOptions,
        statusCode: 422,
        response: response,
      ),
    );

    await expectLater(
      repository.login(email: 'an', password: 'long-test-password'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.httpStatus, 'status', 422)
            .having((error) => error.code, 'code', 'VALIDATION_FAILED')
            .having((error) => error.fieldErrors, 'fieldErrors', {
              'email': ['Email không hợp lệ.'],
            }),
      ),
    );
  });

  test('rejects account data with a wrong field type', () async {
    when(() => dio.get<Object?>('/me')).thenAnswer(
      (_) async => _response('/me', 200, {
        'data': {..._profile, 'id': '7'},
      }),
    );

    await expectLater(
      repository.me(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'INVALID_RESPONSE',
        ),
      ),
    );
  });
}
