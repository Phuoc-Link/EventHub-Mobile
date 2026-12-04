import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/notification_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../core/widgets/read_error_view.dart';
import '../../data/notification_item.dart';
import '../providers/notifications_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _submitting = false;
  Timer? _retryTimer;
  int _retrySeconds = 0;

  NotificationsController get _controller =>
      ref.read(notificationsProvider.notifier);
  bool get _canWrite => !_submitting && _retrySeconds == 0;

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshFromGesture() async {
    final state = ref.read(notificationsProvider);
    if (state.error case ApiException(httpStatus: 429)) return;
    ref.invalidate(unreadNotificationCountProvider);
    await _controller.refresh();
  }

  Future<void> _openNotification(NotificationItem item) => _write(() async {
    final saved = await _controller.markRead(item.id);
    if (!mounted || saved == null) return;

    // Phản hồi có thể đã mất liên kết nếu buổi bị xóa sau khi mở danh sách.
    final path = saved.schedulePath;
    if (path == null) {
      ToastHelper.show(context, NotificationStrings.targetMissing);
      return;
    }
    unawaited(context.push<void>(path));
  });

  Future<void> _markAllRead() => _write(() async {
    await _controller.markAllRead();
  });

  Future<void> _write(Future<void> Function() action) async {
    if (!_canWrite) return;
    setState(() => _submitting = true);
    try {
      await action();
    } on Exception catch (error) {
      if (!mounted) return;
      if (error
          case ApiException(httpStatus: 429, retryAfter: final int seconds)
          when seconds > 0) {
        _startCooldown(seconds);
      }
      final message = switch (error) {
        ApiException(:final message) ||
        NetworkException(:final message) => message,
        _ => AppStrings.unexpectedError,
      };
      ToastHelper.show(context, message, type: ToastType.error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _startCooldown(int seconds) {
    _retrySeconds = seconds;
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = seconds - timer.tick;
      setState(() => _retrySeconds = remaining);
      if (remaining <= 0) timer.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    final unreadCount = ref
        .watch(unreadNotificationCountProvider)
        .asData
        ?.value;
    final error = state.error;
    final loadMoreError = state.loadMoreError;
    final hasUnread =
        (unreadCount ?? 0) > 0 || state.items.any((item) => item.isUnread);

    return Scaffold(
      appBar: AppBar(title: const Text(NotificationStrings.title)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshFromGesture,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (state.isLoading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.items.isEmpty && !hasUnread)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: error == null
                        ? const Text(NotificationStrings.empty)
                        : ReadErrorView(
                            error: error,
                            onRetry: _controller.refresh,
                          ),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: _canWrite && hasUnread
                              ? _markAllRead
                              : null,
                          icon: const Icon(Icons.done_all),
                          label: const Text(NotificationStrings.readAll),
                        ),
                        if (_retrySeconds > 0)
                          Text(AppStrings.retryAfter(_retrySeconds)),
                      ],
                    ),
                  ),
                ),
                if (error != null)
                  SliverToBoxAdapter(
                    child: ReadErrorView(
                      error: error,
                      compact: true,
                      onRetry: _controller.refresh,
                    ),
                  ),
                SliverList.builder(
                  itemCount: state.items.length,
                  itemBuilder: (_, index) {
                    final item = state.items[index];
                    final navigable = item.schedulePath != null;
                    return _NotificationRow(
                      item: item,
                      onTap: navigable && _canWrite
                          ? () => _openNotification(item)
                          : null,
                    );
                  },
                ),
                if (state.isLoadingMore)
                  const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  )
                else if (loadMoreError != null)
                  SliverToBoxAdapter(
                    child: ReadErrorView(
                      error: loadMoreError,
                      compact: true,
                      onRetry: _controller.loadMore,
                    ),
                  )
                else if (state.hasMore)
                  SliverToBoxAdapter(
                    child: Center(
                      child: TextButton(
                        onPressed: state.isRefreshing
                            ? null
                            : _controller.loadMore,
                        child: const Text(NotificationStrings.loadMore),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.item, this.onTap});

  final NotificationItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: item.isUnread ? NotificationStrings.unread : null,
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 6),
            tileColor: item.isUnread
                ? colors.primary.withValues(alpha: 0.07)
                : null,
            onTap: onTap,
            title: Text(
              item.message,
              style: item.isUnread
                  ? const TextStyle(fontWeight: FontWeight.w600)
                  : null,
            ),
            subtitle: Text(DateFormatter.displayTimestamp(item.createdAt)),
            trailing: item.schedulePath == null
                ? null
                : const Icon(Icons.chevron_right),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }
}
