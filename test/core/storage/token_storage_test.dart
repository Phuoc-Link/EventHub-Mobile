import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/storage/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('writes and clears only the session key in secure storage', () async {
    FlutterSecureStorage.setMockInitialValues({'other': 'keep'});
    const tokens = TokenStorage();
    const secureStorage = FlutterSecureStorage();

    expect(await tokens.read(), isNull);
    await tokens.write('session-token');
    expect(await tokens.read(), 'session-token');

    await tokens.clear();
    expect(await tokens.read(), isNull);
    expect(await secureStorage.read(key: 'other'), 'keep');
  });
}
