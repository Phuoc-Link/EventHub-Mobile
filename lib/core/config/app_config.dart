import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_strings.dart';

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

final class AppConfig {
  const AppConfig._(this._apiUri, this._debug);

  factory AppConfig.fromEnvironment() {
    return AppConfig.fromBaseUrl(
      const String.fromEnvironment('API_BASE_URL'),
      debug: kDebugMode,
    );
  }

  factory AppConfig.fromBaseUrl(String baseUrl, {bool debug = false}) {
    var value = baseUrl.trim();
    if (value.isEmpty) {
      if (!debug) {
        throw StateError(AppStrings.missingApiBaseUrl);
      }
      value = 'http://10.0.2.2:8000';
    }

    final uri = Uri.tryParse(value);
    if (uri == null || !_isHttpUrl(uri) || uri.hasQuery || uri.hasFragment) {
      throw StateError(AppStrings.invalidApiBaseUrl);
    }
    if (!debug && uri.scheme != 'https') {
      throw StateError(AppStrings.requiresHttps);
    }

    final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
    final apiPath = path.endsWith('/api/v1') ? path : '$path/api/v1';
    return AppConfig._(uri.replace(path: apiPath), debug);
  }

  final Uri _apiUri;
  final bool _debug;

  Uri get apiUri => _apiUri;
  String get apiBaseUrl => _apiUri.toString();

  Uri? imageUri(String? value) {
    if (value == null) {
      return null;
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !_isHttpUrl(uri)) {
      return null;
    }
    if (_debug && (uri.host == 'localhost' || uri.host == '127.0.0.1')) {
      // Giữ đường dẫn và tham số ảnh khi thay địa chỉ local cho thiết bị.
      return uri.replace(
        scheme: _apiUri.scheme,
        host: _apiUri.host,
        port: _apiUri.port,
      );
    }
    return uri;
  }

  String? imageUrl(String? value) => imageUri(value)?.toString();

  static bool _isHttpUrl(Uri uri) {
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
  }
}
