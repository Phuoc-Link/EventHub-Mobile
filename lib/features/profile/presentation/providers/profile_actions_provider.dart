import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/update_profile_input.dart';
import '../../data/profile_repository.dart';

final profileActionsProvider =
    NotifierProvider.autoDispose<ProfileActionsController, ProfileActionState>(
      ProfileActionsController.new,
    );

final class ProfileActionState {
  const ProfileActionState({
    this.isSubmitting = false,
    this.retryAfterSeconds = 0,
  });

  final bool isSubmitting;
  final int retryAfterSeconds;
}

class ProfileActionsController extends Notifier<ProfileActionState> {
  Timer? _retryTimer;
  CancelToken? _requestToken;

  @override
  ProfileActionState build() {
    // Đổi phiên sẽ hủy yêu cầu chờ gửi và đặt lại thời gian chờ của phiên cũ.
    ref.watch(
      authProvider.select((session) => (session.status, session.user?.id)),
    );
    ref.onDispose(() {
      _retryTimer?.cancel();
      _requestToken?.cancel();
    });
    _requestToken = null;
    return const ProfileActionState();
  }

  Future<UserModel?> update(UpdateProfileInput input) async {
    final user = ref.read(authProvider).user;
    if (user == null || state.isSubmitting || state.retryAfterSeconds > 0) {
      return null;
    }

    final auth = ref.read(authProvider.notifier);
    final revision = auth.sessionRevision;
    if (revision == null) return null;
    final token = CancelToken();
    final pending = ref.keepAlive();
    _requestToken = token;
    state = const ProfileActionState(isSubmitting: true);
    try {
      final updated = await ref
          .read(profileRepositoryProvider)
          .update(input, cancelToken: token);
      if (!ref.mounted ||
          token.isCancelled ||
          auth.sessionRevision != revision) {
        return null;
      }
      if (updated.id != user.id) {
        throw const ApiException(
          httpStatus: 200,
          code: 'INVALID_RESPONSE',
          message: AppStrings.invalidAuthResponse,
        );
      }
      return auth.applyProfile(updated, sessionRevision: revision)
          ? updated
          : null;
    } on Exception catch (error) {
      if (!ref.mounted ||
          token.isCancelled ||
          auth.sessionRevision != revision) {
        return null;
      }
      if (error
          case ApiException(httpStatus: 429, retryAfter: final int seconds)
          when seconds > 0) {
        _startCooldown(seconds);
      }
      rethrow;
    } finally {
      if (ref.mounted && identical(_requestToken, token)) {
        _requestToken = null;
        state = ProfileActionState(retryAfterSeconds: state.retryAfterSeconds);
      }
      pending.close();
    }
  }

  void _startCooldown(int seconds) {
    final cooldown = ref.keepAlive();
    state = ProfileActionState(isSubmitting: true, retryAfterSeconds: seconds);
    _retryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = seconds - timer.tick;
      state = ProfileActionState(retryAfterSeconds: remaining);
      if (remaining == 0) {
        timer.cancel();
        cooldown.close();
      }
    });
  }
}
