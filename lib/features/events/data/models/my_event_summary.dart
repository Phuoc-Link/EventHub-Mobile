import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/date_formatter.dart';
import 'schedule_model.dart';

class MyEventSummary {
  const MyEventSummary({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.status,
    required this.createdAt,
    this.cancelledAt,
    required this.schedules,
    required this.canEdit,
    required this.canCancelEvent,
    required this.canDelete,
  });

  factory MyEventSummary.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'title': final String title,
      'image_url': final String? imageUrl,
      'status': final String status,
      'created_at': final String createdAt,
      'cancelled_at': final String? cancelledAt,
      'schedules': final List<Object?> schedules,
      'can_edit': final bool canEdit,
      'can_cancel_event': final bool canCancelEvent,
      'can_delete': final bool canDelete,
    }) {
      DateFormatter.parseApiTimestamp(createdAt);
      if (cancelledAt != null) DateFormatter.parseApiTimestamp(cancelledAt);
      return MyEventSummary(
        id: id,
        title: title,
        imageUrl: imageUrl,
        status: EventStatus.fromJson(status),
        createdAt: createdAt,
        cancelledAt: cancelledAt,
        // Lịch của chủ sự kiện bao gồm mọi buổi, kể cả buổi đã kết thúc.
        schedules: List.unmodifiable([
          for (final schedule in schedules)
            if (schedule is Map<String, dynamic>)
              ScheduleModel.fromJson(schedule)
            else
              throw const FormatException('Invalid event schedule.'),
        ]),
        canEdit: canEdit,
        canCancelEvent: canCancelEvent,
        canDelete: canDelete,
      );
    }
    throw const FormatException('Invalid owned event summary.');
  }

  final int id;
  final String title;
  final String? imageUrl;
  final EventStatus status;
  final String createdAt;
  final String? cancelledAt;
  final List<ScheduleModel> schedules;
  final bool canEdit;
  final bool canCancelEvent;
  final bool canDelete;
}
