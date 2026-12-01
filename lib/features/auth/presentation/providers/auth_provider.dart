import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../data/auth_repository.dart';
import '../../data/models/user_model.dart';

enum AuthStatus { checking, signedOut, authenticated, unavailable }

class AuthState {
  const AuthState._(this.status, {this.user, this.message});

  const AuthState.checking() : this._(AuthStatus.checking);

  const AuthState.signedOut({String? message})
    : this._(AuthStatus.signedOut, message: message);

  const AuthState.authenticated(UserModel user)
    : this._(AuthStatus.authenticated, user: user);

  const AuthState.unavailable(String message)
    : this._(AuthStatus.unavailable, message: message);

  final AuthStatus status;
  final UserModel? user;
  final String? message;
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => const TokenStorage(),
);

final dioProvider = Provider<Dio>((ref) {
  final dio = createDio(
    config: ref.watch(appConfigProvider),
    tokens: ref.watch(tokenStorageProvider),
    onUnauthorized: (requestToken) async {
      if (ref.mounted) {
        await ref.read(authProvider.notifier).handleUnauthorized(requestToken);
      }
    },
  );
  ref.onDispose(dio.close);
  return dio;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider)),
);

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  Future<void>? _restoration;
  Future<void> _storageChanges = Future.value();
  String? _activeToken;
  int _revision = 0;

  int? get sessionRevision => _activeToken == null ? null : _revision;

  bool applyProfile(UserModel user, {required int sessionRevision}) {
    // ID giống nhau vẫn có thể thuộc lần đăng nhập khác.
    if (_activeToken == null ||
        !_isCurrent(sessionRevision) ||
        state.user?.id != user.id) {
      return false;
    }
    state = AuthState.authenticated(user);
    return true;
  }

  TokenStorage get _tokens => ref.read(tokenStorageProvider);
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    scheduleMicrotask(() {
      if (ref.mounted && _revision == 0) {
        unawaited(restoreSession());
      }
    });
    return const AuthState.checking();
  }

  Future<void> restoreSession() async {
    final restorable = _restoration;
    if (restorable != null) {
      return restorable;
    }

    final restoration = _restoreSession();
    _restoration = restoration;
    try {
      await restoration;
    } finally {
      _restoration = null;
    }
  }

  Future<void> _restoreSession() async {
    final revision = ++_revision;
    state = const AuthState.checking();
    try {
      // Chờ mọi cập nhật token trước đó để lần thử lại đọc đúng phiên.
      await _storageChanges;
      if (!_isCurrent(revision)) return;
      final token = await _tokens.read();
      if (!_isCurrent(revision)) return;
      _activeToken = token?.isNotEmpty == true ? token : null;
      if (_activeToken == null) {
        state = const AuthState.signedOut();
        return;
      }

      final user = await _repository.me();
      if (_isCurrent(revision)) {
        state = AuthState.authenticated(user);
      }
    } on ApiException catch (error) {
      if (!_isCurrent(revision)) return;
      if (error.httpStatus == 401) {
        await handleUnauthorized(_activeToken);
      } else {
        state = const AuthState.unavailable(AppStrings.authError);
      }
    } on NetworkException catch (error) {
      // Lỗi kết nối chưa chứng minh token hết hạn; giữ token cho lần thử lại.
      if (_isCurrent(revision)) state = AuthState.unavailable(error.message);
    } on Exception {
      if (_isCurrent(revision)) {
        state = const AuthState.unavailable(AppStrings.authError);
      }
    }
  }

  Future<void> login({required String email, required String password}) async {
    final revision = ++_revision;
    state = const AuthState.signedOut();
    final result = await _repository.login(email: email, password: password);
    if (!_isCurrent(revision)) return;

    try {
      await _changeStoredToken(() async {
        if (!_isCurrent(revision)) return;
        await _tokens.write(result.token);
        if (!_isCurrent(revision)) return;
        _activeToken = result.token;
        state = AuthState.authenticated(result.user);
      });
    } on Exception {
      throw const ApiException(
        httpStatus: 0,
        code: 'TOKEN_STORAGE_FAILED',
        message: AppStrings.tokenStorageError,
      );
    }
  }

  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) => _repository.register(
    fullName: fullName,
    email: email,
    password: password,
    passwordConfirmation: passwordConfirmation,
  );

  Future<void> logout() async {
    final revision = ++_revision;
    _activeToken = null;
    try {
      await _repository.logout();
    } on ApiException {
      // Vẫn đóng phiên trên thiết bị nếu máy chủ từ chối yêu cầu.
    } on NetworkException {
      // Mất mạng không được chặn thao tác đăng xuất trên thiết bị.
    } finally {
      final cleared = await _clearStoredToken(revision);
      if (_isCurrent(revision)) {
        state = AuthState.signedOut(
          message: cleared ? null : AppStrings.logoutStorageError,
        );
      }
    }
  }

  Future<void> handleUnauthorized(String? requestToken) async {
    // Phản hồi của yêu cầu cũ không được xóa token của lần đăng nhập mới.
    if (requestToken == null || requestToken != _activeToken) return;
    final revision = ++_revision;
    _activeToken = null;
    await _clearStoredToken(revision);
    if (_isCurrent(revision)) {
      state = const AuthState.signedOut(message: AppStrings.sessionExpired);
    }
  }

  Future<bool> _clearStoredToken(int revision) async {
    if (!_isCurrent(revision)) return true;
    final tokens = _tokens;
    try {
      await _changeStoredToken(() async {
        if (_isCurrent(revision)) await tokens.clear();
      });
      return true;
    } on Exception {
      return false;
    }
  }

  Future<void> _changeStoredToken(Future<void> Function() change) {
    // Tuần tự hóa lưu và xóa để yêu cầu cũ không ghi đè thao tác mới.
    final operation = _storageChanges.then((_) => change());
    _storageChanges = operation.then((_) {}, onError: (Object error) {});
    return operation;
  }

  bool _isCurrent(int revision) => ref.mounted && revision == _revision;
}
