import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/image_upload_strings.dart';
import 'package:mobile/core/constants/profile_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/widgets/account_avatar.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/profile/data/models/update_profile_input.dart';
import 'package:mobile/features/profile/data/profile_repository.dart';
import 'package:mobile/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:mobile/features/profile/presentation/screens/profile_screen.dart';
import 'package:mocktail/mocktail.dart';

class _AuthRepository extends Mock implements AuthRepository {}

class _ProfileRepository extends Mock implements ProfileRepository {}

class _SessionToken extends TokenStorage {
  @override
  Future<String?> read() async => 'test-session';
}

const _hasAvatar = UserModel(
  id: 1,
  fullName: 'Nguyễn An',
  email: 'an@example.test',
  role: 'user',
  // URL không tải được để dùng ảnh dự phòng mà vẫn thử xóa ảnh đã lưu.
  avatarUrl: '/avatar-unavailable.png',
  address: '12 phố Hoa',
);

const _withoutAvatar = UserModel(
  id: 1,
  fullName: 'Nguyễn An',
  email: 'an@example.test',
  role: 'user',
);

final _name = find.widgetWithText(TextFormField, AppStrings.fullName);
final _address = find.widgetWithText(TextFormField, AppStrings.profileAddress);
final _save = find.widgetWithText(FilledButton, ProfileStrings.save);

void main() {
  setUpAll(() => registerFallbackValue(const UpdateProfileInput()));

  testWidgets('clears address and avatar in a narrow dark profile form', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _ProfileRepository();
    final pending = Completer<UserModel>();
    when(() => repository.update(any(), cancelToken: any(named: 'cancelToken')))
        .thenAnswer((_) => pending.future);

    await _openEditor(tester, repository, user: _hasAvatar, dark: true);
    expect(Theme.of(tester.element(_name)).brightness, Brightness.dark);
    expect(tester.widget<FilledButton>(_save).onPressed, isNull);
    await tester.enterText(_address, '   ');
    await tester.tap(find.text(ImageUploadStrings.removeAvatar));
    await tester.pumpAndSettle();
    expect(find.text(ImageUploadStrings.chooseAvatar), findsOneWidget);
    await _tapSave(tester);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<TextFormField>(_name).enabled, isFalse);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    final request =
        verify(
              () => repository.update(
                captureAny(),
                cancelToken: any(named: 'cancelToken'),
              ),
            ).captured.single
            as UpdateProfileInput;
    expect(request.fullName, isNull);
    expect(request.updateAddress, isTrue);
    expect(request.address, isNull);
    expect(request.removeAvatar, isTrue);
    expect(request.avatar, isNull);

    pending.complete(_withoutAvatar);
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text(AppStrings.noAddress), findsOneWidget);
    expect(
      tester.widget<AccountAvatar>(find.byType(AccountAvatar)).url,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('sends a picked avatar and keeps the existing address', (
    tester,
  ) async {
    final repository = _ProfileRepository();
    const updated = UserModel(
      id: 1,
      fullName: 'Nguyễn Ánh',
      email: 'an@example.test',
      role: 'user',
      address: '12 phố Hoa',
      avatarUrl: '/avatar-updated.png',
    );
    when(() => repository.update(any(), cancelToken: any(named: 'cancelToken')))
        .thenAnswer((_) async => updated);

    await _openEditor(
      tester,
      repository,
      user: _hasAvatar,
      pickImage: () async => XFile.fromData(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
        ),
        name: 'portrait.png',
      ),
    );
    await tester.tap(find.text(ImageUploadStrings.changeAvatar));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(ImageUploadStrings.avatarPreview),
      findsOneWidget,
    );
    await tester.enterText(_name, '  Nguyễn Ánh  ');
    await tester.pumpAndSettle();
    await _tapSave(tester);
    await tester.pumpAndSettle();

    final request =
        verify(
              () => repository.update(
                captureAny(),
                cancelToken: any(named: 'cancelToken'),
              ),
            ).captured.single
            as UpdateProfileInput;
    expect(request.fullName, 'Nguyễn Ánh');
    expect(request.updateAddress, isFalse);
    expect(request.removeAvatar, isFalse);
    expect(request.avatar?.mimeType, 'image/png');
    expect(find.text(updated.fullName), findsOneWidget);
    expect(find.text(updated.address!), findsOneWidget);
    expect(
      tester.widget<AccountAvatar>(find.byType(AccountAvatar)).url,
      updated.avatarUrl,
    );
  });

  testWidgets('shows server errors by field and confirms leaving the draft', (
    tester,
  ) async {
    final repository = _ProfileRepository();
    const fieldError = 'Máy chủ từ chối địa chỉ này.';
    when(() => repository.update(any(), cancelToken: any(named: 'cancelToken')))
        .thenThrow(
          const ApiException(
            httpStatus: 422,
            code: 'VALIDATION_FAILED',
            message: 'Dữ liệu không hợp lệ.',
            fieldErrors: {
              'address': [fieldError],
            },
          ),
        );

    await _openEditor(tester, repository, user: _withoutAvatar);
    await tester.enterText(_address, '12 phố Hoa');
    await tester.pumpAndSettle();
    await _tapSave(tester);
    await tester.pumpAndSettle();
    expect(find.text(fieldError), findsOneWidget);
    expect(find.text('12 phố Hoa'), findsOneWidget);
    expect(find.text('Dữ liệu không hợp lệ.'), findsNothing);

    await tester.enterText(_address, '14 phố Hoa');
    await tester.pumpAndSettle();
    expect(find.text(fieldError), findsNothing);
    await tester.tap(find.byTooltip(AppStrings.goBack));
    await tester.pumpAndSettle();
    expect(find.text(ProfileStrings.discardTitle), findsOneWidget);
    await tester.tap(find.text(ProfileStrings.continueEditing));
    await tester.pumpAndSettle();
    expect(find.text('14 phố Hoa'), findsOneWidget);
    await tester.tap(find.byTooltip(AppStrings.goBack));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ProfileStrings.discard));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text(AppStrings.noAddress), findsOneWidget);
  });

  testWidgets('disables saving until the server retry interval elapses', (
    tester,
  ) async {
    final repository = _ProfileRepository();
    when(() => repository.update(any(), cancelToken: any(named: 'cancelToken')))
        .thenThrow(
          ApiException(
            httpStatus: 429,
            code: 'TOO_MANY_REQUESTS',
            message: AppStrings.retryAfter(2),
            retryAfter: 2,
          ),
        );
    await _openEditor(tester, repository, user: _withoutAvatar);
    await tester.enterText(_name, 'Trần Nam');
    await tester.pumpAndSettle();
    await _tapSave(tester);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.retryAfter(2)), findsOneWidget);
    expect(tester.widget<FilledButton>(_save).onPressed, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(AppStrings.retryAfter(2)), findsNothing);
    expect(tester.widget<FilledButton>(_save).onPressed, isNotNull);
    verify(
      () => repository.update(any(), cancelToken: any(named: 'cancelToken')),
    ).called(1);
  });
}

Future<void> _openEditor(
  WidgetTester tester,
  ProfileRepository repository, {
  required UserModel user,
  bool dark = false,
  Future<XFile?> Function()? pickImage,
}) async {
  final auth = _AuthRepository();
  when(auth.me).thenAnswer((_) async => user);
  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Scaffold(body: ProfileScreen()),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (_, _) => EditProfileScreen(pickImage: pickImage),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(_SessionToken()),
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(repository),
        appConfigProvider.overrideWithValue(
          AppConfig.fromBaseUrl('https://api.example.test'),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(ProfileStrings.edit));
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.ensureVisible(_save);
  await tester.tap(_save);
}
