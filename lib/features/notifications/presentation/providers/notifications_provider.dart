import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/pagination/page_result.dart';
import '../../../../core/pagination/paginated_notifier.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/notification_item.dart';
import '../../data/notification_repository.dart';

final unreadNotificationCountProvider = FutureProvider.autoDispose<int>((ref) {
  final recipient = ref.watch(authProvider.select((state) => state.user?.id));
  if (recipient == null) return 0;
  return ref.watch(notificationRepositoryProvider).unreadCount();
}, retry: (_, _) => null);

final notificationsProvider =
    NotifierProvider.autoDispose<
      NotificationsController,
      PaginatedState<NotificationItem, int?>
    >(NotificationsController.new);

class NotificationsController
    extends PaginatedNotifier<NotificationItem, int?> {
  Object? _pendingWrite;

  @override
  PaginatedState<NotificationItem, int?> build() {
    ref.watch(authProvider.select((state) => state.user?.id));
    _pendingWrite = null;
    return super.build();
  }

  @override
  int? get initialFilters => ref.read(authProvider).user?.id;

  @override
  Future<PageResult<NotificationItem>> fetchPage(
    int? recipient,
    int page,
  ) async {
    if (recipient == null) {
      return PageResult(
        items: const [],
        currentPage: page,
        perPage: 20,
        lastPage: 1,
        total: 0,
        next: null,
      );
    }
    return ref.read(notificationRepositoryProvider).list(page: page);
  }

  Future<NotificationItem?> markRead(int id) =>
      _changeReadState((repository) => repository.markRead(id));

  Future<int?> markAllRead() =>
      _changeReadState((repository) => repository.markAllRead());

  Future<T?> _changeReadState<T>(
    Future<T> Function(NotificationRepository) operation,
  ) async {
    final recipient = ref.read(authProvider).user?.id;
    if (recipient == null || _pendingWrite != null) return null;

    final session = ref.read(authProvider.notifier).sessionRevision;
    final write = Object();
    _pendingWrite = write;
    final pending = ref.keepAlive();

    try {
      final result = await operation(ref.read(notificationRepositoryProvider));
      if (!_matchesSession(recipient, session)) return null;

      // Bỏ kết quả tải trang cũ để trạng thái đã đọc trên danh sách và chuông khớp nhau.
      ref.invalidate(unreadNotificationCountProvider);
      unawaited(refresh(supersede: true));
      return result;
    } on Exception {
      if (!_matchesSession(recipient, session)) return null;
      rethrow;
    } finally {
      if (identical(_pendingWrite, write)) _pendingWrite = null;
      pending.close();
    }
  }

  bool _matchesSession(int recipient, int? session) =>
      ref.mounted &&
      ref.read(authProvider).user?.id == recipient &&
      ref.read(authProvider.notifier).sessionRevision == session;
}
