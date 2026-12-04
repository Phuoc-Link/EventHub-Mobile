import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/event_repository.dart';
import '../../data/models/place_suggestion.dart';

final placeSearchProvider = NotifierProvider.autoDispose
    .family<PlaceSearchController, PlaceSearchState, Object>(
      PlaceSearchController.new,
    );

final class PlaceSearchState {
  const PlaceSearchState({
    this.query = '',
    this.result,
    this.retryAfterSeconds = 0,
  });

  final String query;
  final AsyncValue<List<PlaceSuggestion>>? result;
  final int retryAfterSeconds;

  bool get canSearch => query.runes.length >= 3 && query.runes.length <= 200;
}

class PlaceSearchController extends Notifier<PlaceSearchState> {
  PlaceSearchController(Object _);

  Timer? _debounce;
  Timer? _cooldown;
  CancelToken? _pendingRequest;
  int _revision = 0;

  @override
  PlaceSearchState build() {
    ref.onDispose(() {
      _debounce?.cancel();
      _cooldown?.cancel();
      _pendingRequest?.cancel();
    });
    return const PlaceSearchState();
  }

  void changeQuery(String text) {
    final query = text.trim();
    if (query == state.query) return;
    _queue(query);
  }

  void retry() {
    if (state.canSearch && state.retryAfterSeconds == 0) _queue(state.query);
  }

  void _queue(String query) {
    // Đổi từ khóa ngay trong lúc chờ cũng loại kết quả thuộc lần tìm cũ.
    final revision = ++_revision;
    _debounce?.cancel();
    _pendingRequest?.cancel();
    final next = PlaceSearchState(
      query: query,
      retryAfterSeconds: state.retryAfterSeconds,
    );
    state = next;
    if (!next.canSearch || next.retryAfterSeconds > 0) return;

    state = PlaceSearchState(query: query, result: const AsyncLoading());
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => unawaited(_fetch(query, revision)),
    );
  }

  Future<void> _fetch(String query, int revision) async {
    final token = CancelToken();
    _pendingRequest = token;
    try {
      final matches = await ref
          .read(eventRepositoryProvider)
          .autocompletePlaces(query, cancelToken: token);
      if (!_isCurrent(revision)) return;
      state = PlaceSearchState(query: query, result: AsyncData(matches));
    } on Exception catch (error, stackTrace) {
      if (!_isCurrent(revision)) return;
      state = PlaceSearchState(
        query: query,
        result: AsyncError(error, stackTrace),
      );
      if (error
          case ApiException(httpStatus: 429, retryAfter: final int seconds)
          when seconds > 0) {
        _waitBeforeRetry(seconds);
      }
    } finally {
      if (identical(_pendingRequest, token)) _pendingRequest = null;
    }
  }

  bool _isCurrent(int revision) => ref.mounted && _revision == revision;

  void _waitBeforeRetry(int seconds) {
    void setRemaining(int remaining) {
      state = PlaceSearchState(
        query: state.query,
        result: state.result,
        retryAfterSeconds: remaining,
      );
    }

    setRemaining(seconds);
    _cooldown = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = seconds - timer.tick;
      setRemaining(remaining);
      if (remaining == 0) timer.cancel();
    });
  }
}
