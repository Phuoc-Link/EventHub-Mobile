import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'page_result.dart';

enum _PageActivity { idle, loading, refreshing, loadingMore }

final class PaginatedState<T, F> {
  const PaginatedState._({
    required this.filters,
    required this.items,
    this._page,
    this._activity = _PageActivity.idle,
    this.error,
    this.loadMoreError,
  });

  final F filters;
  final List<T> items;
  final Object? error;
  final Object? loadMoreError;
  final PageResult<T>? _page;
  final _PageActivity _activity;

  bool get isLoading => _activity == _PageActivity.loading;
  bool get isRefreshing => _activity == _PageActivity.refreshing;
  bool get isLoadingMore => _activity == _PageActivity.loadingMore;
  bool get hasMore => _page?.next != null;
  int get currentPage => _page?.currentPage ?? 0;
  int? get perPage => _page?.perPage;
  int? get lastPage => _page?.lastPage;
  int? get total => _page?.total;
}

abstract class PaginatedNotifier<T, F> extends Notifier<PaginatedState<T, F>> {
  int _revision = 0;

  F get initialFilters;

  Future<PageResult<T>> fetchPage(F filters, int page);

  @override
  PaginatedState<T, F> build() {
    final filters = initialFilters;
    final revision = ++_revision;
    scheduleMicrotask(() {
      if (_isCurrent(revision)) {
        unawaited(_loadFirst(filters, keepItems: false));
      }
    });
    return PaginatedState._(
      filters: filters,
      items: const [],
      activity: _PageActivity.loading,
    );
  }

  Future<void> applyFilters(F filters) async {
    if (!ref.mounted || state.filters == filters) return;
    await _loadFirst(filters, keepItems: false);
  }

  Future<void> refresh({bool supersede = false}) async {
    if (!ref.mounted ||
        (!supersede && (state.isLoading || state.isRefreshing))) {
      return;
    }
    await _loadFirst(state.filters, keepItems: true);
  }

  Future<void> loadMore() async {
    if (!ref.mounted) return;
    final previous = state;
    if (previous._activity != _PageActivity.idle || !previous.hasMore) return;

    final revision = ++_revision;
    state = PaginatedState._(
      filters: previous.filters,
      items: previous.items,
      page: previous._page,
      activity: _PageActivity.loadingMore,
      error: previous.error,
    );

    try {
      // Dùng cùng bộ lọc và số trang, tránh gửi Bearer tới hostname của link.
      final page = await _checkedPage(
        previous.filters,
        previous.currentPage + 1,
      );
      if (!_isCurrent(revision)) return;
      state = PaginatedState._(
        filters: previous.filters,
        items: List.unmodifiable([...previous.items, ...page.items]),
        page: page,
        error: previous.error,
      );
    } on Exception catch (error) {
      if (!_isCurrent(revision)) return;
      state = PaginatedState._(
        filters: previous.filters,
        items: previous.items,
        page: previous._page,
        error: previous.error,
        loadMoreError: error,
      );
    }
  }

  Future<void> _loadFirst(F filters, {required bool keepItems}) async {
    final before = state;
    final List<T> items = keepItems ? before.items : const [];
    final previousPage = keepItems ? before._page : null;
    final revision = ++_revision;
    state = PaginatedState._(
      filters: filters,
      items: items,
      page: previousPage,
      activity: items.isEmpty
          ? _PageActivity.loading
          : _PageActivity.refreshing,
    );

    try {
      final page = await _checkedPage(filters, 1);
      // Lần làm mới hoặc đổi bộ lọc có thể kết thúc trước yêu cầu đang chờ.
      if (!_isCurrent(revision)) return;
      state = PaginatedState._(filters: filters, items: page.items, page: page);
    } on Exception catch (error) {
      if (!_isCurrent(revision)) return;
      state = PaginatedState._(
        filters: filters,
        items: items,
        page: previousPage,
        error: error,
        loadMoreError: keepItems ? before.loadMoreError : null,
      );
    }
  }

  Future<PageResult<T>> _checkedPage(F filters, int requestedPage) async {
    final page = await fetchPage(filters, requestedPage);
    if (page.currentPage != requestedPage) {
      throw const FormatException('Unexpected page number in response.');
    }
    return page;
  }

  bool _isCurrent(int revision) => ref.mounted && revision == _revision;
}
