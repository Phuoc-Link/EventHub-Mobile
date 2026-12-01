import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/event_repository.dart';
import '../../data/models/create_event_input.dart';
import '../../data/models/event_detail.dart';
import '../../data/models/update_event_input.dart';
import 'event_detail_provider.dart';
import 'event_read_refresh.dart';

final eventEditDetailProvider = FutureProvider.autoDispose
    .family<EventDetail, int>(
      (ref, eventId) => ref.watch(eventRepositoryProvider).detail(eventId),
      retry: (_, _) => null,
    );

final eventFormProvider = NotifierProvider.autoDispose
    .family<EventFormController, EventFormState, int?>(EventFormController.new);

final class EventFormState {
  const EventFormState({this.isSubmitting = false, this.retryAfterSeconds = 0});

  final bool isSubmitting;
  final int retryAfterSeconds;
}

class EventFormController extends Notifier<EventFormState> {
  EventFormController(this._ownerId);

  final int? _ownerId;
  Timer? _retryTimer;

  @override
  EventFormState build() {
    ref.onDispose(() => _retryTimer?.cancel());
    return const EventFormState();
  }

  Future<EventDetail?> create(CreateEventInput input) =>
      _submit((repository) => repository.create(input));

  Future<EventDetail?> update(int eventId, UpdateEventInput input) =>
      _submit((repository) => repository.update(eventId, input));

  Future<EventDetail> refreshDetail(int eventId) =>
      ref.refresh(eventDetailProvider(eventId).future);

  Future<EventDetail?> _submit(
    Future<EventDetail> Function(EventRepository repository) send,
  ) async {
    if (state.isSubmitting || state.retryAfterSeconds > 0) return null;

    final pending = ref.keepAlive();
    state = const EventFormState(isSubmitting: true);
    try {
      final event = await send(ref.read(eventRepositoryProvider));
      if (!_matchesOwner) return null;

      ref.invalidate(eventDetailProvider(event.id));
      refreshEventLists(ref);
      return event;
    } on ApiException catch (error) {
      final wait = error.retryAfter ?? 0;
      if (_matchesOwner && error.httpStatus == 429 && wait > 0) {
        _startCooldown(wait);
      }
      rethrow;
    } finally {
      if (ref.mounted) {
        state = EventFormState(retryAfterSeconds: state.retryAfterSeconds);
      }
      pending.close();
    }
  }

  bool get _matchesOwner =>
      ref.mounted && ref.read(authProvider).user?.id == _ownerId;

  void _startCooldown(int seconds) {
    final cooldown = ref.keepAlive();
    state = EventFormState(isSubmitting: true, retryAfterSeconds: seconds);
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = seconds - timer.tick;
      state = EventFormState(retryAfterSeconds: remaining);
      if (remaining == 0) {
        timer.cancel();
        cooldown.close();
      }
    });
  }
}
