import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mobile/features/auth/data/models/login_result.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MemoryTokenStorage extends Fake implements TokenStorage {
  _MemoryTokenStorage([this.token]);

  String? token;
  int clears = 0;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> clear() async {
    token = null;
    clears++;
  }
}

const _user = UserModel(
  id: 7,
  fullName: 'Nguyễn An',
  email: 'an@example.test',
  role: 'user',
);

const _result = LoginResult(
  token: 'new-session-token',
  tokenType: 'Bearer',
  expiresAt: '01-01-2027 10:20:30',
  user: _user,
);

void main() {
  late _MockAuthRepository repository;

  setUp(() => repository = _MockAuthRepository());

  ProviderContainer createContainer(_MemoryTokenStorage tokens) {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        tokenStorageProvider.overrideWithValue(tokens),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('startup without a token does not call me', () async {
    final container = createContainer(_MemoryTokenStorage());

    expect(container.read(authProvider).status, AuthStatus.checking);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(authProvider).status, AuthStatus.signedOut);
    verifyNever(() => repository.me());
  });

  test('login saves the token and a reopened app checks it using me', () async {
    final tokens = _MemoryTokenStorage();
    final first = createContainer(tokens);
    final auth = first.read(authProvider.notifier);
    when(
      () => repository.login(
        email: 'an@example.test',
        password: 'long-test-password',
      ),
    ).thenAnswer((_) async => _result);

    await auth.login(email: 'an@example.test', password: 'long-test-password');

    expect(tokens.token, _result.token);
    expect(first.read(authProvider).status, AuthStatus.authenticated);
    expect(first.read(authProvider).user, same(_user));

    when(() => repository.me()).thenAnswer((_) async => _user);
    final reopened = createContainer(tokens);
    await reopened.read(authProvider.notifier).restoreSession();

    expect(reopened.read(authProvider).status, AuthStatus.authenticated);
    expect(reopened.read(authProvider).user, same(_user));
    verify(() => repository.me()).called(1);
  });

  test('restore clears an invalid token and reports expiry', () async {
    final tokens = _MemoryTokenStorage('expired-token');
    final container = createContainer(tokens);
    when(() => repository.me()).thenThrow(
      const ApiException(
        httpStatus: 401,
        code: 'UNAUTHENTICATED',
        message: 'Vui lòng đăng nhập.',
      ),
    );

    await container.read(authProvider.notifier).restoreSession();

    expect(container.read(authProvider).status, AuthStatus.signedOut);
    expect(container.read(authProvider).message, AppStrings.sessionExpired);
    expect(tokens.token, isNull);
    expect(tokens.clears, 1);
  });

  test('restore keeps the token offline and recovers after retry', () async {
    final tokens = _MemoryTokenStorage('kept-token');
    final container = createContainer(tokens);
    final auth = container.read(authProvider.notifier);
    when(() => repository.me()).thenThrow(const NetworkException());

    await auth.restoreSession();

    expect(container.read(authProvider).status, AuthStatus.unavailable);
    expect(tokens.token, 'kept-token');
    expect(tokens.clears, 0);

    when(() => repository.me()).thenAnswer((_) async => _user);
    await auth.restoreSession();

    expect(container.read(authProvider).status, AuthStatus.authenticated);
  });

  test(
    'unauthorized responses from previous sessions do not clear a new token',
    () async {
      final tokens = _MemoryTokenStorage();
      final container = createContainer(tokens);
      final auth = container.read(authProvider.notifier);
      when(
        () => repository.login(
          email: 'an@example.test',
          password: 'long-test-password',
        ),
      ).thenAnswer((_) async => _result);
      await auth.login(
        email: 'an@example.test',
        password: 'long-test-password',
      );

      await auth.handleUnauthorized('old-session-token');
      await auth.handleUnauthorized(null);

      expect(container.read(authProvider).status, AuthStatus.authenticated);
      expect(tokens.token, _result.token);

      await auth.handleUnauthorized(_result.token);

      expect(container.read(authProvider).status, AuthStatus.signedOut);
      expect(container.read(authProvider).message, AppStrings.sessionExpired);
      expect(tokens.token, isNull);
    },
  );

  test('logout clears the local token even if the API is offline', () async {
    final tokens = _MemoryTokenStorage('kept-token');
    final container = createContainer(tokens);
    final auth = container.read(authProvider.notifier);
    when(() => repository.me()).thenAnswer((_) async => _user);
    await auth.restoreSession();
    when(() => repository.logout()).thenAnswer((_) async {
      // Yêu cầu thu hồi vẫn cần token hiện tại trước khi xóa cục bộ.
      expect(tokens.token, 'kept-token');
      throw const NetworkException();
    });

    await auth.logout();

    expect(container.read(authProvider).status, AuthStatus.signedOut);
    expect(tokens.token, isNull);
    expect(tokens.clears, 1);
    verify(() => repository.logout()).called(1);
  });
}
