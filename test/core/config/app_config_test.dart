import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/constants/app_strings.dart';

void main() {
  test('defaults to the Android emulator address in debug', () {
    final config = AppConfig.fromBaseUrl('', debug: true);

    expect(config.apiBaseUrl, 'http://10.0.2.2:8000/api/v1');
  });

  test('requires the API address in release mode', () {
    expect(
      () => AppConfig.fromBaseUrl(''),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          AppStrings.missingApiBaseUrl,
        ),
      ),
    );
  });

  test('rejects a plaintext API address outside debug mode', () {
    expect(
      () => AppConfig.fromBaseUrl('http://192.168.1.10:8000'),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          AppStrings.requiresHttps,
        ),
      ),
    );
    expect(
      AppConfig.fromBaseUrl('http://192.168.1.10:8000', debug: true).apiBaseUrl,
      'http://192.168.1.10:8000/api/v1',
    );
  });

  test('joins the API path once and keeps the deployment directory', () {
    expect(
      AppConfig.fromBaseUrl(' https://eventhub.example.com/demo/ ').apiBaseUrl,
      'https://eventhub.example.com/demo/api/v1',
    );
    expect(
      AppConfig.fromBaseUrl('https://eventhub.example.com/demo/api/v1/')
          .apiBaseUrl,
      'https://eventhub.example.com/demo/api/v1',
    );
  });

  test('rejects malformed addresses and addresses carrying credentials', () {
    for (final input in [
      'api.example.com',
      'https://',
      'ftp://api.example.com',
      'https://alice:secret@api.example.com',
      'https://api.example.com?foo=1',
      'https://api.example.com#fragment',
    ]) {
      expect(() => AppConfig.fromBaseUrl(input), throwsStateError);
    }
  });

  test('rewrites only debug loopback images and preserves path and query', () {
    const httpsBase = 'https://eventhub.example.com:9443';
    final debug = AppConfig.fromBaseUrl(httpsBase, debug: true);
    final release = AppConfig.fromBaseUrl(httpsBase);
    const loopback = 'http://127.0.0.1:8000/storage/a%20b.jpg?v=2';
    const localhost = 'http://localhost/storage/a%20b.jpg?v=2';
    const remote = 'https://images.example.com/storage/a%20b.jpg?v=2';

    expect(debug.imageUrl(loopback), '$httpsBase/storage/a%20b.jpg?v=2');
    expect(debug.imageUrl(localhost), debug.imageUrl(loopback));
    expect(release.imageUrl(loopback), loopback);
    expect(debug.imageUrl(remote), remote);
    expect(debug.imageUrl(null), isNull);
    expect(debug.imageUrl('/storage/local.png'), isNull);
  });
}
