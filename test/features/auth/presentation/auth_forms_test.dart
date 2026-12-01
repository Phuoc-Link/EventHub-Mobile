import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:mobile/features/auth/presentation/screens/register_screen.dart';

class _FormAuthController extends AuthController {
  _FormAuthController({this.failure, this.pendingLogin, this.sessionMessage});

  final ApiException? failure;
  final Completer<void>? pendingLogin;
  final String? sessionMessage;
  int loginAttempts = 0;

  @override
  AuthState build() => AuthState.signedOut(message: sessionMessage);

  @override
  Future<void> login({required String email, required String password}) async {
    loginAttempts++;
    if (failure case final error?) throw error;
    await pendingLogin?.future;
  }

  @override
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async => UserModel(
    id: 1,
    fullName: fullName,
    email: email.toLowerCase(),
    role: 'user',
  );
}

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> _mount(WidgetTester tester, Widget app, _FormAuthController auth) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith(() => auth)],
      child: app,
    ),
  );
}

Future<void> _fillLogin(WidgetTester tester) async {
  await tester.enterText(_field(AppStrings.email), 'account@example.test');
  await tester.enterText(_field(AppStrings.password), 'new-pass-123');
}

void main() {
  testWidgets('gắn lỗi 422 của máy chủ vào đúng ô rồi xóa khi sửa', (
    tester,
  ) async {
    const emailError = 'Email này không được máy chủ chấp nhận.';
    final auth = _FormAuthController(
      failure: const ApiException(
        httpStatus: 422,
        code: 'VALIDATION_FAILED',
        message: 'Dữ liệu gửi lên không hợp lệ.',
        fieldErrors: {
          'email': [emailError],
        },
      ),
    );
    await _mount(
      tester,
      MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
      auth,
    );
    await _fillLogin(tester);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    final email = tester.widget<TextField>(_field(AppStrings.email));
    final password = tester.widget<TextField>(_field(AppStrings.password));
    expect(email.decoration?.errorText, emailError);
    expect(password.decoration?.errorText, isNull);

    await tester.enterText(_field(AppStrings.email), 'next@example.test');
    await tester.pumpAndSettle();
    expect(find.text(emailError), findsNothing);
  });

  testWidgets('hiện lý do phiên hết hạn và lỗi sai thông tin ở cuối form', (
    tester,
  ) async {
    final auth = _FormAuthController(
      sessionMessage: AppStrings.sessionExpired,
      failure: const ApiException(
        httpStatus: 422,
        code: 'INVALID_CREDENTIALS',
        message: AppStrings.invalidCredentials,
      ),
    );
    await _mount(
      tester,
      MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
      auth,
    );
    expect(find.text(AppStrings.sessionExpired), findsOneWidget);
    await _fillLogin(tester);
    await tester.pump();
    expect(find.text(AppStrings.sessionExpired), findsNothing);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    final error = find.text(AppStrings.invalidCredentials);
    expect(error, findsOneWidget);
    expect(
      tester.getTopLeft(error).dy,
      greaterThan(tester.getBottomLeft(_field(AppStrings.password)).dy),
    );
  });

  testWidgets('khóa nút trong khi gửi và trong thời gian Retry-After', (
    tester,
  ) async {
    final pending = Completer<void>();
    final auth = _FormAuthController(pendingLogin: pending);
    await _mount(
      tester,
      MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
      auth,
    );
    await _fillLogin(tester);
    final button = find.byType(FilledButton);
    final press = tester.widget<FilledButton>(button).onPressed!;
    press();
    press();
    await tester.pump();
    expect(auth.loginAttempts, 1);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    pending.completeError(
      const ApiException(
        httpStatus: 429,
        code: 'TOO_MANY_REQUESTS',
        message: AppStrings.retryLater,
        retryAfter: 15,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.retryAfter(15)), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hai ô mật khẩu mở độc lập trên màn hình hẹp chế độ tối', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 520);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _mount(
      tester,
      MaterialApp(theme: AppTheme.dark, home: const RegisterScreen()),
      _FormAuthController(),
    );
    final password = _field(AppStrings.password);
    final confirmation = _field(AppStrings.passwordConfirmation);
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    expect(tester.widget<TextField>(confirmation).obscureText, isTrue);

    final firstToggle = find.byIcon(Icons.visibility_outlined).first;
    await tester.ensureVisible(firstToggle);
    await tester.tap(firstToggle);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(password).obscureText, isFalse);
    expect(tester.widget<TextField>(confirmation).obscureText, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('đăng ký xong chuyển về đăng nhập với email được điền sẵn', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/register',
      routes: [
        GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
        GoRoute(
          path: '/login',
          builder: (_, state) =>
              LoginScreen(initialEmail: state.uri.queryParameters['email']),
        ),
      ],
    );
    addTearDown(router.dispose);
    await _mount(
      tester,
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      _FormAuthController(),
    );
    await tester.enterText(_field(AppStrings.fullName), 'Nguyễn An');
    await tester.enterText(_field(AppStrings.email), 'An@Example.Test');
    await tester.enterText(_field(AppStrings.password), 'new-pass-123');
    await tester.enterText(
      _field(AppStrings.passwordConfirmation),
      'new-pass-123',
    );
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.signInTitle), findsOneWidget);
    expect(find.text('an@example.test'), findsOneWidget);
    expect(find.text(AppStrings.accountCreated), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.accountCreated), findsNothing);
  });
}
