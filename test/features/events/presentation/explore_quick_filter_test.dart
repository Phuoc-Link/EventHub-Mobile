import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/events/presentation/utils/explore_quick_filter.dart';

void main() {
  test('upcoming omits date bounds', () {
    expect(ExploreQuickFilter.upcoming.dateRange(DateTime.utc(2026, 12, 2)), (
      startDate: null,
      endDate: null,
    ));
  });

  test(
    'today follows Vietnam midnight and tomorrow crosses month and year',
    () {
      final beforeMidnight = DateTime.utc(2026, 12, 31, 16, 59);
      final afterMidnight = DateTime.utc(2026, 12, 31, 17);
      final lastDayOfYear = DateTime.utc(2026, 12, 31);
      final firstDayOfYear = DateTime.utc(2027);
      expect(ExploreQuickFilter.today.dateRange(beforeMidnight), (
        startDate: lastDayOfYear,
        endDate: lastDayOfYear,
      ));
      expect(ExploreQuickFilter.today.dateRange(afterMidnight), (
        startDate: firstDayOfYear,
        endDate: firstDayOfYear,
      ));
      expect(ExploreQuickFilter.tomorrow.dateRange(beforeMidnight), (
        startDate: firstDayOfYear,
        endDate: firstDayOfYear,
      ));
    },
  );

  test('weekend includes Saturday and Sunday on weekdays and Saturdays', () {
    final expected = (
      startDate: DateTime.utc(2026, 12, 5),
      endDate: DateTime.utc(2026, 12, 6),
    );
    expect(
      ExploreQuickFilter.weekend.dateRange(DateTime.utc(2026, 12, 2)),
      expected,
    );
    // 17:00 thứ Sáu theo UTC đã là 00:00 thứ Bảy ở Việt Nam.
    expect(
      ExploreQuickFilter.weekend.dateRange(DateTime.utc(2026, 12, 4, 17)),
      expected,
    );
  });

  test(
    'weekend only includes the current Sunday at Vietnam Sunday midnight',
    () {
      final sunday = DateTime.utc(2026, 12, 6);
      expect(
        ExploreQuickFilter.weekend.dateRange(DateTime.utc(2026, 12, 5, 17)),
        (startDate: sunday, endDate: sunday),
      );
    },
  );
}
