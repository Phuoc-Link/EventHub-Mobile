import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/api_exception.dart';

mixin AuthFormFeedback<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final _fieldErrors = <String, String>{};
  String? _error;
  Timer? _retryTimer;
  int _retrySeconds = 0;
  bool _submitting = false;

  Set<String> get formFields;
  bool get submitting => _submitting;
  bool get submissionBlocked => _submitting || _retrySeconds > 0;
  String? get formError =>
      _retrySeconds > 0 ? AppStrings.retryAfter(_retrySeconds) : _error;
  String? serverError(String field) => _fieldErrors[field];

  void onFieldChanged(String field) {
    if (!_fieldErrors.containsKey(field) && _error == null) return;
    setState(() {
      _fieldErrors.remove(field);
      _error = null;
    });
  }

  Future<void> submitRequest(Future<void> Function() request) async {
    if (submissionBlocked) return;
    setState(() {
      _submitting = true;
      _error = null;
      _fieldErrors.clear();
    });
    try {
      await request();
    } on ApiException catch (error) {
      if (mounted) _showApiError(error);
    } on NetworkException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showApiError(ApiException error) {
    setState(() {
      _error = error.message;
      if (error.code == 'VALIDATION_FAILED') {
        for (final field in formFields) {
          final messages = error.fieldErrors[field];
          if (messages != null && messages.isNotEmpty) {
            _fieldErrors[field] = messages.first;
          }
        }
        // Lỗi có ô tương ứng hiển thị cạnh ô, giữ lỗi toàn form cho khóa lạ.
        if (_fieldErrors.isNotEmpty &&
            error.fieldErrors.keys.every(formFields.contains)) {
          _error = null;
        }
      }
    });
    if (error.httpStatus == 429 && (error.retryAfter ?? 0) > 0) {
      _startRetryTimer(error.retryAfter!);
    }
  }

  void _startRetryTimer(int seconds) {
    _retryTimer?.cancel();
    final expiresAt = DateTime.now().add(Duration(seconds: seconds));
    setState(() => _retrySeconds = seconds);
    // Tính từ mốc hết hạn để khi quay lại app không phải chờ lại đủ số giây.
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = expiresAt.difference(DateTime.now()).inMilliseconds;
      final next = remaining > 0 ? (remaining + 999) ~/ 1000 : 0;
      setState(() {
        _retrySeconds = next;
        if (next == 0) _error = null;
      });
      if (next == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }
}
