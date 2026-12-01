import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum ToastType { success, warning, error, info }

abstract final class ToastHelper {
  static final _dismissals = Expando<VoidCallback>();

  static void show(
    BuildContext context,
    String message, {
    ToastType type = ToastType.info,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    // Giữ một toast trên cùng để hai thông báo không che nhau.
    _dismissals[overlay]?.call();
    late final OverlayEntry entry;

    void dismiss() {
      if (_dismissals[overlay] != dismiss) return;
      _dismissals[overlay] = null;
      entry.remove();
      entry.dispose();
    }

    entry = OverlayEntry(
      builder: (_) => _TopToast(message: message, type: type, dismiss: dismiss),
    );
    _dismissals[overlay] = dismiss;
    overlay.insert(entry);
  }
}

class _TopToast extends StatefulWidget {
  const _TopToast({
    required this.message,
    required this.type,
    required this.dismiss,
  });

  final String message;
  final ToastType type;
  final VoidCallback dismiss;

  @override
  State<_TopToast> createState() => _TopToastState();
}

class _TopToastState extends State<_TopToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _position;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..forward();
    _position = Tween(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(_controller.drive(CurveTween(curve: Curves.easeOutCubic)));
    _timer = Timer(const Duration(seconds: 3), () {
      _controller.reverse().whenCompleteOrCancel(widget.dismiss);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final feedback = theme.extension<FeedbackColors>();
    final (color, icon) = switch (widget.type) {
      ToastType.success => (
        feedback?.success ?? colors.tertiary,
        Icons.check_circle_outline,
      ),
      ToastType.warning => (
        feedback?.warning ?? colors.tertiary,
        Icons.warning_amber_rounded,
      ),
      ToastType.error => (feedback?.error ?? colors.error, Icons.error_outline),
      ToastType.info => (feedback?.info ?? colors.primary, Icons.info_outline),
    };

    return Positioned(
      top: 0,
      left: 16,
      right: 16,
      child: SafeArea(
        bottom: false,
        child: IgnorePointer(
          child: ClipRect(
            child: SlideTransition(
              position: _position,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Material(
                        color: colors.surface,
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: color),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Icon(icon, color: color),
                              const SizedBox(width: 12),
                              Expanded(child: Text(widget.message)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
