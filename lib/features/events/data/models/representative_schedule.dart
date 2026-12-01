import '../../../../core/utils/date_formatter.dart';

class RepresentativeSchedule {
  const RepresentativeSchedule({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.location,
  });

  factory RepresentativeSchedule.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'date': final String date,
      'start_time': final String startTime,
      'end_time': final String endTime,
      'location': final String location,
    }) {
      // Giữ đủ giây như API, đồng thời loại ngày giờ sai trước khi hiển thị.
      DateFormatter.parseApiDate(date);
      DateFormatter.parseApiTime(startTime);
      DateFormatter.parseApiTime(endTime);
      return RepresentativeSchedule(
        id: id,
        date: date,
        startTime: startTime,
        endTime: endTime,
        location: location,
      );
    }
    throw const FormatException('Invalid schedule summary.');
  }

  final int id;
  final String date;
  final String startTime;
  final String endTime;
  final String location;
}
