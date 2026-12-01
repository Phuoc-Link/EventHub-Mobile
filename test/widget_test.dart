import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/app.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/constants/app_strings.dart';
import 'package:mobile/core/constants/event_form_strings.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mobile/features/auth/data/models/user_model.dart';
import 'package:mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:mobile/features/events/data/event_repository.dart';
import 'package:mobile/features/events/data/models/event_summary.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements AuthRepository {}

class _EventRepository extends Mock implements EventRepository {}

class _MemoryTokenStorage extends TokenStorage {
  _MemoryTokenStorage(this.value);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;

  @override
  Future<void> clear() async => value = null;
}

const _user = UserModel(
  id: 1,
  fullName: 'Nguyễn An',
  email: 'an@example.test',
  role: 'user',
);

Future<void> _openApp(
  WidgetTester tester,
  _Repository repository,
  _MemoryTokenStorage storage,
) async {
  final events = _EventRepository();
  when(() => events.discover(page: 1, query: '')).thenAnswer(
    (_) async => PageResult<EventSummary>(
      items: const [],
      currentPage: 1,
      perPage: 20,
      lastPage: 1,
      total: 0,
      next: null,
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig.fromBaseUrl('https://api.example.test'),
        ),
        tokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(repository),
        eventRepositoryProvider.overrideWithValue(events),
      ],
      child: const EventHubApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'restores a session and logs out even when the server is offline',
    (tester) async {
      final repository = _Repository();
      final storage = _MemoryTokenStorage('stored-test-session');
      when(repository.me).thenAnswer((_) async => _user);
      when(repository.logout).thenThrow(const NetworkException());
      await _openApp(tester, repository, storage);

      expect(find.text(AppStrings.explore), findsOneWidget);
      final create = find.byTooltip(AppStrings.createEvent);
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(AppBar, AppStrings.createEvent),
        findsOneWidget,
      );
      final title = find.widgetWithText(TextFormField, EventFormStrings.title);
      await tester.ensureVisible(title);
      await tester.enterText(title, 'Sự kiện đang nhập');
      final context = tester.element(find.byType(AppBar));
      await tester.tap(
        find.byTooltip(MaterialLocalizations.of(context).backButtonTooltip),
      );
      await tester.pumpAndSettle();
      expect(find.text(EventFormStrings.discardedTitle), findsOneWidget);
      await tester.tap(find.text(EventFormStrings.discard));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.explore), findsOneWidget);

      await tester.tap(find.byTooltip(AppStrings.profile));
      await tester.pumpAndSettle();
      expect(find.text(_user.fullName), findsOneWidget);
      expect(find.text(_user.email), findsOneWidget);

      await tester.tap(find.text(AppStrings.logOut));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, AppStrings.logOut));
      await tester.pumpAndSettle();
      expect(storage.value, isNull);
      expect(find.text(AppStrings.explore), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(2));

      await tester.pumpWidget(const SizedBox.shrink());
      await _openApp(tester, repository, storage);
      expect(find.byType(TextFormField), findsNWidgets(2));
      verify(repository.me).called(1);
      verify(repository.logout).called(1);
    },
  );

  testWidgets(
    'expired token returns to login and reports the expired session',
    (tester) async {
      final repository = _Repository();
      final storage = _MemoryTokenStorage('expired-test-session');
      when(repository.me).thenThrow(
        const ApiException(
          httpStatus: 401,
          code: 'UNAUTHENTICATED',
          message: 'Vui lòng đăng nhập.',
        ),
      );
      await _openApp(tester, repository, storage);

      expect(storage.value, isNull);
      expect(find.text(AppStrings.sessionExpired), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
    },
  );

  testWidgets('splash keeps the token offline and retries validation', (
    tester,
  ) async {
    final repository = _Repository();
    final storage = _MemoryTokenStorage('stored-test-session');
    var attempts = 0;
    when(repository.me).thenAnswer((_) async {
      if (attempts++ == 0) throw const NetworkException();
      return _user;
    });
    await _openApp(tester, repository, storage);

    expect(storage.value, 'stored-test-session');
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
    await tester.tap(find.text(AppStrings.tryAgain));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.explore), findsOneWidget);
    expect(attempts, 2);
  });
}
