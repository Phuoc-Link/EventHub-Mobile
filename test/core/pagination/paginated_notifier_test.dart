import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/pagination/page_result.dart';
import 'package:mobile/core/pagination/paginated_notifier.dart';

class _Request {
  _Request(this.filters, this.number);

  final String filters;
  final int number;
  final response = Completer<PageResult<String>>();

  void complete(List<String> items, {bool hasMore = false}) {
    response.complete(
      PageResult(
        items: items,
        currentPage: number,
        perPage: 5,
        lastPage: 2,
        total: 7,
        next: hasMore ? '/events?page=99' : null,
      ),
    );
  }
}

final _requestsProvider = Provider<List<_Request>>((ref) => []);
final _pagerProvider =
    NotifierProvider<_StringPager, PaginatedState<String, String>>(
      _StringPager.new,
    );

class _StringPager extends PaginatedNotifier<String, String> {
  @override
  String get initialFilters => 'mặc định';

  @override
  Future<PageResult<String>> fetchPage(String filters, int page) {
    final request = _Request(filters, page);
    ref.read(_requestsProvider).add(request);
    return request.response.future;
  }
}

const _offline = NetworkException();

Future<void> _runMicrotasks() => Future<void>.delayed(Duration.zero);

void main() {
  late ProviderContainer container;
  late List<_Request> requests;
  late _StringPager pager;

  PaginatedState<String, String> readState() => container.read(_pagerProvider);

  setUp(() async {
    container = ProviderContainer();
    addTearDown(container.dispose);
    requests = container.read(_requestsProvider);
    pager = container.read(_pagerProvider.notifier);
    await _runMicrotasks();
  });

  Future<void> completeFirst(List<String> items, {bool hasMore = false}) async {
    requests.single.complete(items, hasMore: hasMore);
    await _runMicrotasks();
  }

  test('loads page 1 and appends once with the same filters', () async {
    expect(readState().isLoading, isTrue);
    expect((requests.single.filters, requests.single.number), ('mặc định', 1));
    await completeFirst(['a'], hasMore: true);

    final append = pager.loadMore();
    await pager.loadMore();
    expect(requests, hasLength(2));
    expect((requests.last.filters, requests.last.number), ('mặc định', 2));
    expect(readState().isLoadingMore, isTrue);
    expect(readState().items, ['a']);

    requests.last.complete(['b']);
    await append;

    expect(readState().items, ['a', 'b']);
    expect(readState().currentPage, 2);
    expect(readState().perPage, 5);
    expect(readState().total, 7);
    expect(readState().hasMore, isFalse);
    await pager.loadMore();
    expect(requests, hasLength(2));
  });

  test('reports an initial error and allows retry from page 1', () async {
    requests.single.response.completeError(_offline);
    await _runMicrotasks();
    expect(readState().isLoading, isFalse);
    expect(readState().items, isEmpty);
    expect(readState().error, same(_offline));

    final retry = pager.refresh();
    expect(requests.last.number, 1);
    requests.last.complete(['a']);
    await retry;

    expect(readState().error, isNull);
    expect(readState().items, ['a']);
  });

  test('keeps the list on append error and retries the same page', () async {
    await completeFirst(['a'], hasMore: true);

    final append = pager.loadMore();
    requests.last.response.completeError(_offline);
    await append;

    expect(readState().items, ['a']);
    expect(readState().loadMoreError, same(_offline));
    expect(readState().isLoadingMore, isFalse);
    expect(readState().currentPage, 1);

    final retry = pager.loadMore();
    expect(requests.last.number, 2);
    requests.last.complete(['b']);
    await retry;

    expect(readState().items, ['a', 'b']);
    expect(readState().loadMoreError, isNull);
  });

  test('refresh retains data on failure and replaces it on retry', () async {
    await completeFirst(['a'], hasMore: true);
    final append = pager.loadMore();
    requests.last.complete(['b']);
    await append;

    final refresh = pager.refresh();
    await pager.refresh();
    expect(requests, hasLength(3));
    expect(requests.last.number, 1);
    expect(readState().isRefreshing, isTrue);
    expect(readState().items, ['a', 'b']);
    requests.last.response.completeError(_offline);
    await refresh;

    expect(readState().items, ['a', 'b']);
    expect(readState().currentPage, 2);
    expect(readState().error, same(_offline));

    final retry = pager.refresh();
    requests.last.complete(['c']);
    await retry;

    expect(readState().items, ['c']);
    expect(readState().currentPage, 1);
    expect(readState().error, isNull);
  });

  test('ignores a stale response after filters change', () async {
    final old = requests.single;
    final changed = pager.applyFilters('đã hủy');
    expect(readState().filters, 'đã hủy');
    expect(readState().isLoading, isTrue);
    expect(readState().items, isEmpty);
    expect((requests.last.filters, requests.last.number), ('đã hủy', 1));

    requests.last.complete(['mới'], hasMore: true);
    await changed;
    old.complete(['cũ']);
    await _runMicrotasks();
    expect(readState().items, ['mới']);
    expect(readState().hasMore, isTrue);

    final append = pager.loadMore();
    expect((requests.last.filters, requests.last.number), ('đã hủy', 2));
    requests.last.complete(['khác']);
    await append;
    expect(readState().items, ['mới', 'khác']);
  });

  test('refresh discards a previously requested next page', () async {
    await completeFirst(['a'], hasMore: true);
    final append = pager.loadMore();
    final oldPage = requests.last;
    final refresh = pager.refresh();

    requests.last.complete(['c']);
    await refresh;
    oldPage.complete(['b']);
    await append;

    expect(readState().items, ['c']);
    expect(readState().currentPage, 1);
    expect(readState().isLoadingMore, isFalse);
  });
}
