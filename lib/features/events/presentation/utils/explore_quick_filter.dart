import '../../../../core/constants/explore_strings.dart';
import '../../../../core/utils/date_formatter.dart';

typedef ExploreDateRange = ({DateTime? startDate, DateTime? endDate});

enum ExploreQuickFilter {
  upcoming(ExploreStrings.upcoming),
  today(ExploreStrings.today),
  tomorrow(ExploreStrings.tomorrow),
  weekend(ExploreStrings.weekend);

  const ExploreQuickFilter(this.label);

  final String label;

  ExploreDateRange dateRange(DateTime now) {
    // Dùng các thành phần ngày Việt Nam khi đồng hồ thiết bị ở múi giờ khác.
    final vietnamTime = now.toUtc().add(DateFormatter.vietnamOffset);
    final date = DateTime.utc(
      vietnamTime.year,
      vietnamTime.month,
      vietnamTime.day,
    );

    return switch (this) {
      upcoming => (startDate: null, endDate: null),
      today => (startDate: date, endDate: date),
      tomorrow => (
        startDate: date.add(const Duration(days: 1)),
        endDate: date.add(const Duration(days: 1)),
      ),
      weekend => _weekend(date),
    };
  }

  static ExploreDateRange _weekend(DateTime date) {
    if (date.weekday == DateTime.sunday) {
      return (startDate: date, endDate: date);
    }

    final saturday = date.add(Duration(days: DateTime.saturday - date.weekday));
    return (
      startDate: saturday,
      endDate: saturday.add(const Duration(days: 1)),
    );
  }
}
