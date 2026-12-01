final class PageResult<T> {
  PageResult({
    required List<T> items,
    required this.currentPage,
    required this.perPage,
    required this.lastPage,
    required this.total,
    required this.next,
    this.first,
    this.last,
    this.prev,
  }) : items = List.unmodifiable(items);

  factory PageResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) decode,
  ) {
    if (json
        case {
          'data': final List<Object?> data,
          'meta': {
            'current_page': final int currentPage,
            'per_page': final int perPage,
            'last_page': final int lastPage,
            'total': final int total,
          },
          'links': final Map<String, dynamic> links,
        }
        when currentPage > 0 &&
            perPage > 0 &&
            lastPage > 0 &&
            total >= 0 &&
            links.containsKey('next')) {
      final items = <T>[];
      for (final item in data) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid item in a paginated response.');
        }
        items.add(decode(item));
      }

      return PageResult(
        items: items,
        currentPage: currentPage,
        perPage: perPage,
        lastPage: lastPage,
        total: total,
        next: _link(links['next']),
        first: _link(links['first']),
        last: _link(links['last']),
        prev: _link(links['prev']),
      );
    }

    throw const FormatException('Invalid paginated response.');
  }

  final List<T> items;
  final int currentPage;
  final int perPage;
  final int lastPage;
  final int total;
  final String? next;
  final String? first;
  final String? last;
  final String? prev;

  static String? _link(Object? link) => switch (link) {
    null => null,
    String value when value.isNotEmpty => value,
    _ => throw const FormatException('Invalid pagination link.'),
  };
}
