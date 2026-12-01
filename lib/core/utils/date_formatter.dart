import 'package:intl/intl.dart';

abstract final class DateFormatter {
  static const vietnamOffset = Duration(hours: 7);

  static DateTime parseApiDate(String value) => _parse(value, 'dd-MM-yyyy');

  static DateTime parseApiTime(String value) => _parse(value, 'HH:mm:ss');

  static DateTime parseApiTimestamp(String value) {
    // Diễn giải các thành phần ngày giờ theo UTC+7, độc lập múi giờ thiết bị.
    return _parse(value, 'dd-MM-yyyy HH:mm:ss').subtract(vietnamOffset);
  }

  static DateTime scheduleStartUtc(String date, String time) {
    return parseApiTimestamp('$date $time');
  }

  static String formatApiDate(DateTime vietnamDate) {
    return DateFormat('dd-MM-yyyy', 'vi').format(vietnamDate);
  }

  static String formatApiTime(DateTime vietnamTime) {
    return DateFormat('HH:mm:ss', 'vi').format(vietnamTime);
  }

  static String displayDate(DateTime vietnamDate) {
    return DateFormat('dd/MM/yyyy', 'vi').format(vietnamDate);
  }

  static String displayShortDate(DateTime vietnamDate) {
    return DateFormat('dd/MM', 'vi').format(vietnamDate);
  }

  static String displayWeekdayDate(DateTime vietnamDate) {
    return DateFormat('EEEE, dd/MM/yyyy', 'vi').format(vietnamDate);
  }

  static String displayTime(DateTime vietnamTime) {
    return DateFormat('HH:mm', 'vi').format(vietnamTime);
  }

  static String displayTimestamp(DateTime timestamp) {
    final vietnamTime = timestamp.toUtc().add(vietnamOffset);
    return DateFormat('dd/MM/yyyy HH:mm', 'vi').format(vietnamTime);
  }

  static DateTime _parse(String value, String pattern) {
    final formatter = DateFormat(pattern, 'vi');
    final parsed = formatter.parseStrict(value, true);
    // So lại định dạng để từ chối ngày giờ thiếu số 0 hoặc thừa ký tự.
    if (parsed.year < 1 || formatter.format(parsed) != value) {
      throw const FormatException('Invalid EventHub date or time');
    }
    return parsed;
  }
}
