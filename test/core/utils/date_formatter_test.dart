import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/core/utils/date_formatter.dart';

void main() {
  setUpAll(() => initializeDateFormatting('vi'));

  test('parses an exact calendar date and formats for display and API', () {
    final date = DateFormatter.parseApiDate('29-02-2024');

    expect(date, DateTime.utc(2024, 2, 29));
    expect(DateFormatter.displayDate(date), '29/02/2024');
    expect(DateFormatter.formatApiDate(date), '29-02-2024');
  });

  test('rejects unsupported date, time and timestamp shapes', () {
    for (final input in [
      '31-02-2026',
      '29-02-2025',
      '1-12-2026',
      '01-12-0000',
    ]) {
      expect(() => DateFormatter.parseApiDate(input), throwsFormatException);
    }
    for (final input in ['24:00:00', '01:60:00', '0:00:00', '01:00']) {
      expect(() => DateFormatter.parseApiTime(input), throwsFormatException);
    }
    expect(
      () => DateFormatter.parseApiTimestamp('01-12-2026T01:00:00'),
      throwsFormatException,
    );
  });

  test('preserves API seconds when displaying time without seconds', () {
    final time = DateFormatter.parseApiTime('09:15:22');

    expect(DateFormatter.displayTime(time), '09:15');
    expect(DateFormatter.formatApiTime(time), '09:15:22');
  });

  test('converts Vietnam timestamps via UTC even across midnight', () {
    final timestamp = DateFormatter.scheduleStartUtc('01-12-2026', '00:15:45');

    expect(timestamp, DateTime.utc(2026, 11, 30, 17, 15, 45));
    expect(DateFormatter.displayTimestamp(timestamp), '01/12/2026 00:15');
  });
}
