import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../constants/app_strings.dart';
import '../network/api_exception.dart';
import '../utils/toast_helper.dart';

class ReadErrorView extends StatefulWidget {
  const ReadErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.onNotFound,
    this.compact = false,
  });

  final Object error;
  final VoidCallback onRetry;
  final VoidCallback? onNotFound;
  final bool compact;

  @override
  State<ReadErrorView> createState() => _ReadErrorViewState();
}

class _ReadErrorViewState extends State<ReadErrorView> {
  Timer? _timer;
  int _retrySeconds = 0;

  @override
  void initState() {
    super.initState();
    _updateFeedback();
  }

  @override
  void didUpdateWidget(ReadErrorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.error, oldWidget.error)) _updateFeedback();
  }

  void _updateFeedback() {
    _timer?.cancel();
    final error = widget.error;
    final wait = error is ApiException && error.httpStatus == 429
        ? error.retryAfter ?? 0
        : 0;
    _retrySeconds = wait;
    if (wait > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final remaining = wait - timer.tick;
        if (remaining <= 0) timer.cancel();
        setState(() => _retrySeconds = remaining > 0 ? remaining : 0);
      });
    }

    if (error is ApiException && error.httpStatus == 403) {
      // Đợi màn lỗi gắn vào cây widget thì mới chèn toast.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(widget.error, error)) {
          ToastHelper.show(context, error.message, type: ToastType.error);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    final missing =
        widget.onNotFound != null &&
        error is ApiException &&
        error.httpStatus == 404;
    final message = _retrySeconds > 0
        ? AppStrings.retryAfter(_retrySeconds)
        : switch (error) {
            ApiException(httpStatus: 404) when missing =>
              AppStrings.eventNotFound,
            ApiException(httpStatus: 429, retryAfter: null) =>
              AppStrings.retryLater,
            ApiException(httpStatus: 403 || 429) => AppStrings.readFailed,
            ApiException(:final message) ||
            NetworkException(:final message) => message,
            _ => AppStrings.readFailed,
          };
    return Padding(
      padding: EdgeInsets.all(widget.compact ? 12 : 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!widget.compact) ...[
            Icon(
              missing ? Icons.event_busy_outlined : Icons.error_outline,
              size: 36,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
          ],
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: missing
                ? widget.onNotFound
                : _retrySeconds > 0
                ? null
                : widget.onRetry,
            child: Text(missing ? AppStrings.goBack : AppStrings.tryAgain),
          ),
        ],
      ),
    );
  }
}
