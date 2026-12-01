import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../events/presentation/providers/event_detail_provider.dart';
import '../../../events/presentation/providers/explore_provider.dart';
import '../../data/models/registration_model.dart';
import '../../data/registration_repository.dart';
import 'my_registrations_provider.dart';

final registrationActionsProvider = NotifierProvider.autoDispose
    .family<RegistrationActionsController, RegistrationActionState, int>(
      RegistrationActionsController.new,
    );

final class RegistrationActionState {
  const RegistrationActionState({
    this.isSubmitting = false,
    this.retryAfterSeconds = 0,
  });

  final bool isSubmitting;
  final int retryAfterSeconds;
}

class RegistrationActionsController extends Notifier<RegistrationActionState> {
  RegistrationActionsController(this._eventId);

  final int _eventId;
  Timer? _retryTimer;

  @override
  RegistrationActionState build() {
    ref.onDispose(() => _retryTimer?.cancel());
    return const RegistrationActionState();
  }

  Future<RegistrationModel?> register(int scheduleId) =>
      _submit((repository) => repository.register(scheduleId));

  Future<RegistrationModel?> cancel(int scheduleId) =>
      _submit((repository) => repository.cancel(scheduleId));

  Future<RegistrationModel?> _submit(
    Future<RegistrationModel> Function(RegistrationRepository) operation,
  ) async {
    if (state.isSubmitting || state.retryAfterSeconds > 0) return null;

    final viewerId = ref.read(authProvider).user?.id;
    // Giữ giao dịch đang gửi để đồng bộ cả khi người dùng rời màn hình.
    final pending = ref.keepAlive();
    state = const RegistrationActionState(isSubmitting: true);
    try {
      final registration = await operation(
        ref.read(registrationRepositoryProvider),
      );
      if (_matchesViewer(viewerId)) await _reloadReads();
      return registration;
    } on ApiException catch (error) {
      if (_matchesViewer(viewerId)) {
        final wait = error.retryAfter ?? 0;
        if (error.httpStatus == 429 && wait > 0) _startCooldown(wait);
        if (_needsReload(error)) await _reloadReads();
      }
      rethrow;
    } finally {
      if (ref.mounted) {
        state = RegistrationActionState(
          retryAfterSeconds: state.retryAfterSeconds,
        );
      }
      pending.close();
    }
  }

  bool _matchesViewer(int? viewerId) =>
      ref.mounted && ref.read(authProvider).user?.id == viewerId;

  bool _needsReload(ApiException error) {
    return error.httpStatus == 404 ||
        switch (error.code) {
          'SCHEDULE_FULL' ||
          'SCHEDULE_ALREADY_STARTED' ||
          'EVENT_CANCELLED' ||
          'EVENT_LOCKED' ||
          'SCHEDULE_NOT_EDITABLE' => true,
          _ => false,
        };
  }

  Future<void> _reloadReads() async {
    // Giữ bộ lọc đang dùng ở Khám phá khi thay thế trang đọc từ trước giao dịch.
    if (ref.read(exploreProvider.exists)) {
      unawaited(ref.read(exploreProvider.notifier).refresh(supersede: true));
    }
    if (ref.read(myRegistrationsProvider.exists)) {
      unawaited(
        ref.read(myRegistrationsProvider.notifier).refresh(supersede: true),
      );
    }

    final detail = eventDetailProvider(_eventId);
    if (!ref.read(detail.exists)) return;
    try {
      ref.invalidate(detail);
      await ref.read(detail.future);
    } on Exception {
      // Màn chi tiết hiển thị lỗi tải lại, kết quả ghi vẫn do yêu cầu gốc quyết định.
    }
  }

  void _startCooldown(int seconds) {
    final cooldown = ref.keepAlive();
    state = RegistrationActionState(
      isSubmitting: state.isSubmitting,
      retryAfterSeconds: seconds,
    );
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = seconds - timer.tick;
      state = RegistrationActionState(
        isSubmitting: state.isSubmitting,
        retryAfterSeconds: remaining > 0 ? remaining : 0,
      );
      if (remaining <= 0) {
        timer.cancel();
        cooldown.close();
      }
    });
  }
}
