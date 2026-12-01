import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../events/data/models/schedule_model.dart';

class RegisteredEvent {
  const RegisteredEvent({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.status,
    required this.createdAt,
    this.cancelledAt,
    required this.schedules,
  });

  factory RegisteredEvent.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'title': final String title,
      'image_url': final String? imageUrl,
      'status': final String status,
      'created_at': final String createdAt,
      'cancelled_at': final String? cancelledAt,
      'schedules': final List<Object?> schedules,
    }) {
      DateFormatter.parseApiTimestamp(createdAt);
      if (cancelledAt != null) DateFormatter.parseApiTimestamp(cancelledAt);

      // Máy chủ đã chọn các buổi mà người dùng còn đăng ký.
      return RegisteredEvent(
        id: id,
        title: title,
        imageUrl: imageUrl,
        status: EventStatus.fromJson(status),
        createdAt: createdAt,
        cancelledAt: cancelledAt,
        schedules: List.unmodifiable([
          for (final schedule in schedules)
            if (schedule is Map<String, dynamic>)
              ScheduleModel.fromJson(schedule)
            else
              throw const FormatException('Invalid registered schedule.'),
        ]),
      );
    }
    throw const FormatException('Invalid registered event.');
  }

  final int id;
  final String title;
  final String? imageUrl;
  final EventStatus status;
  final String createdAt;
  final String? cancelledAt;
  final List<ScheduleModel> schedules;
}
