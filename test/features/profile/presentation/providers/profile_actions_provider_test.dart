import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mobile/features/auth/data/models/login_result.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/profile/data/models/update_profile_input.dart';
import 'package:mobile/features/profile/data/profile_repository.dart';
import 'package:mobile/features/profile/presentation/providers/profile_actions_provider.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _MockProfiles extends Mock implements ProfileRepository {}

class _MemoryTokens extends Fake implements TokenStorage {
  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String token) async => _value = token;

  @override
  Future<void> clear() async => _value = null;
}

const _initial = UserModel(
  id: 7,
  fullName: 'Nguyễn An',
  email: 'an@example.test',
  role: 'user',
);

const _updated = UserModel(
  id: 7,
  fullName: 'Nguyễn An Bình',
  email: 'an@example.test',
  role: 'user',
  avatarUrl: 'https://example.test/storage/avatars/avatar.png',
);

const _input = UpdateProfileInput(fullName: 'Nguyễn An Bình');

void main() {
  late _MockAuth repository;
  late _MockProfiles profiles;
  late ProviderContainer container;

  setUp(() {
    repository = _MockAuth();
    profiles = _MockProfiles();
    container = ProviderContainer.test(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        profileRepositoryProvider.overrideWithValue(profiles),
        tokenStorageProvider.overrideWithValue(_MemoryTokens()),
      ],
    );
    container.listen(profileActionsProvider, (_, _) {});
  });

  Future<void> login(String token) {
    when(
      () => repository.login(
        email: _initial.email,
        password: 'test-only-password',
      ),
    ).thenAnswer(
      (_) async => LoginResult(
        token: token,
        tokenType: 'Bearer',
        expiresAt: '01-01-2027 10:20:30',
        user: _initial,
      ),
    );
    return container
        .read(authProvider.notifier)
        .login(email: _initial.email, password: 'test-only-password');
  }

  test(
    'blocks another save and publishes the returned profile to auth',
    () async {
      await login('active-session');
      final result = Completer<UserModel>();
      when(
        () => profiles.update(_input, cancelToken: any(named: 'cancelToken')),
      ).thenAnswer((_) => result.future);
      final actions = container.read(profileActionsProvider.notifier);

      final saving = actions.update(_input);
      expect(container.read(profileActionsProvider).isSubmitting, isTrue);
      expect(await actions.update(_input), isNull);
      result.complete(_updated);

      expect(await saving, same(_updated));
      expect(container.read(authProvider).user, same(_updated));
      expect(container.read(profileActionsProvider).isSubmitting, isFalse);
      verify(
        () => profiles.update(_input, cancelToken: any(named: 'cancelToken')),
      ).called(1);
    },
  );

  test(
    'an older save cannot overwrite a new login for the same account',
    () async {
      await login('first-session');
      final result = Completer<UserModel>();
      when(
        () => profiles.update(_input, cancelToken: any(named: 'cancelToken')),
      ).thenAnswer((_) => result.future);
      when(repository.logout).thenAnswer((_) async {});
      final saving = container
          .read(profileActionsProvider.notifier)
          .update(_input);
      final token =
          verify(
                () => profiles.update(
                  _input,
                  cancelToken: captureAny(named: 'cancelToken'),
                ),
              ).captured.single
              as CancelToken;

      await container.read(authProvider.notifier).logout();
      await login('second-session');
      result.complete(_updated);

      expect(await saving, isNull);
      expect(container.read(profileActionsProvider).isSubmitting, isFalse);
      expect(token.isCancelled, isTrue);
      expect(container.read(authProvider).user, same(_initial));
    },
  );

  testWidgets('429 Retry-After locks saving for the server interval', (
    tester,
  ) async {
    // Phiên và bộ chứa được tạo ngoài đồng hồ giả của widget test.
    await tester.runAsync(() => login('active-session'));
    when(() => profiles.update(_input, cancelToken: any(named: 'cancelToken')))
        .thenThrow(
          const ApiException(
            httpStatus: 429,
            code: 'TOO_MANY_REQUESTS',
            message: 'Thử lại sau.',
            retryAfter: 2,
          ),
        );
    final actions = container.read(profileActionsProvider.notifier);

    await expectLater(actions.update(_input), throwsA(isA<ApiException>()));
    expect(container.read(profileActionsProvider).retryAfterSeconds, 2);
    expect(await actions.update(_input), isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(profileActionsProvider).retryAfterSeconds, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(profileActionsProvider).retryAfterSeconds, 0);
    expect(container.read(profileActionsProvider).isSubmitting, isFalse);
    verify(
      () => profiles.update(_input, cancelToken: any(named: 'cancelToken')),
    ).called(1);
  });
}
