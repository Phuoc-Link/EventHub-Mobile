import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/event_repository.dart';
import 'event_detail_provider.dart';
import 'event_read_refresh.dart';

enum OwnerEventAction { cancel, delete }

typedef _OwnerEvent = ({int eventId, int ownerId});

final eventOwnerActionsProvider = NotifierProvider.autoDispose
    .family<EventOwnerActionsController, EventOwnerActionsState, _OwnerEvent>(
      EventOwnerActionsController.new,
    );

final class EventOwnerActionsState {
  const EventOwnerActionsState({this.pending, this.retryAfterSeconds = 0});

  final OwnerEventAction? pending;
  final int retryAfterSeconds;
}

class EventOwnerActionsController extends Notifier<EventOwnerActionsState> {
  EventOwnerActionsController(this._target);

  final _OwnerEvent _target;
  Timer? _retryTimer;

  @override
  EventOwnerActionsState build() {
    ref.onDispose(() => _retryTimer?.cancel());
    return const EventOwnerActionsState();
  }

  Future<bool> submit(OwnerEventAction action) async {
    if (!_sameOwner || state.pending != null || state.retryAfterSeconds > 0) {
      return false;
    }

    final keepPending = ref.keepAlive();
    final detail = eventDetailProvider(_target.eventId);
    state = EventOwnerActionsState(pending: action);
    try {
      final repository = ref.read(eventRepositoryProvider);
      switch (action) {
        case OwnerEventAction.cancel:
          await repository.cancel(_target.eventId);
        case OwnerEventAction.delete:
          await repository.delete(_target.eventId);
      }
      if (!_sameOwner) return false;

      refreshEventLists(ref);
      if (action == OwnerEventAction.cancel) {
        await _reloadDetail();
      } else {
        ref.invalidate(detail);
      }
      return _sameOwner;
    } on ApiException catch (error) {
      if (_sameOwner) {
        if (error.httpStatus == 429 && (error.retryAfter ?? 0) > 0) {
          _waitBeforeRetry(error.retryAfter!);
        }
        if (error.httpStatus == 404 || error.httpStatus == 409) {
          refreshEventLists(ref);
          await _reloadDetail();
        }
      }
      rethrow;
    } finally {
      if (ref.mounted) {
        state = EventOwnerActionsState(
          retryAfterSeconds: state.retryAfterSeconds,
        );
      }
      keepPending.close();
    }
  }

  bool get _sameOwner =>
      ref.mounted && ref.read(authProvider).user?.id == _target.ownerId;

  Future<void> _reloadDetail() async {
    final detail = eventDetailProvider(_target.eventId);
    if (!ref.read(detail.exists)) return;
    try {
      ref.invalidate(detail);
      await ref.read(detail.future);
    } on Exception {
      // Màn chi tiết tự hiển thị lỗi tải lại. Thao tác ghi vẫn theo API gốc.
    }
  }

  void _waitBeforeRetry(int seconds) {
    final cooldown = ref.keepAlive();
    state = EventOwnerActionsState(
      pending: state.pending,
      retryAfterSeconds: seconds,
    );
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = seconds - timer.tick;
      state = EventOwnerActionsState(
        pending: state.pending,
        retryAfterSeconds: remaining,
      );
      if (remaining == 0) {
        timer.cancel();
        cooldown.close();
      }
    });
  }
}
