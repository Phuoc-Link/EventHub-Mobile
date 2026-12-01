import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/pagination/page_result.dart';

void main() {
  test('decodes the documented data, metadata, and links', () {
    final body = _response();
    final page = PageResult<int>.fromJson(body, _decodeId);

    expect(page.items, [10, 11]);
    expect(page.currentPage, 2);
    expect(page.perPage, 2);
    expect(page.lastPage, 3);
    expect(page.total, 5);
    expect(page.first, '/events?page=1');
    expect(page.last, '/events?page=3');
    expect(page.prev, '/events?page=1');
    expect(page.next, '/events?page=3');
    expect(() => page.items.add(12), throwsUnsupportedError);
  });

  test('keeps the requested page for an empty page beyond the end', () {
    final page = PageResult<int>.fromJson({
      'data': [],
      'meta': {'current_page': 4, 'per_page': 20, 'last_page': 1, 'total': 0},
      'links': {'prev': null, 'next': null},
    }, _decodeId);

    expect(page.items, isEmpty);
    expect(page.currentPage, 4);
    expect(page.total, 0);
    expect(page.next, isNull);
  });

  test('rejects non-object rows and malformed page metadata or links', () {
    expect(
      () => PageResult<int>.fromJson({
        ..._response(),
        'data': [7],
      }, _decodeId),
      throwsFormatException,
    );
    expect(
      () => PageResult<int>.fromJson({
        ..._response(),
        'meta': {
          'current_page': '2',
          'per_page': 2,
          'last_page': 3,
          'total': 5,
        },
      }, _decodeId),
      throwsFormatException,
    );
    expect(
      () => PageResult<int>.fromJson({
        ..._response(),
        'links': {'next': 3},
      }, _decodeId),
      throwsFormatException,
    );
  });
}

int _decodeId(Map<String, dynamic> row) => row['id'] as int;

Map<String, dynamic> _response() => {
  'data': [
    {'id': 10, 'extra': true},
    {'id': 11},
  ],
  'meta': {'current_page': 2, 'per_page': 2, 'last_page': 3, 'total': 5},
  'links': {
    'first': '/events?page=1',
    'last': '/events?page=3',
    'prev': '/events?page=1',
    'next': '/events?page=3',
  },
  'extra': true,
};
