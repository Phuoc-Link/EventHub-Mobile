import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/date_formatter.dart';
import 'creator_model.dart';
import 'schedule_model.dart';

class EventDetail {
  const EventDetail({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.status,
    required this.createdAt,
    this.cancelledAt,
    required this.description,
    required this.creator,
    required this.version,
    required this.updatedAt,
    required this.schedules,
    required this.canEdit,
    required this.canCancelEvent,
    required this.canDelete,
  });

  factory EventDetail.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'title': final String title,
      'image_url': final String? imageUrl,
      'status': final String status,
      'created_at': final String createdAt,
      'cancelled_at': final String? cancelledAt,
      'description': final String description,
      'creator': final Map<String, dynamic> creator,
      'version': final int version,
      'updated_at': final String updatedAt,
      'schedules': final List<dynamic> schedules,
      'can_edit': final bool canEdit,
      'can_cancel_event': final bool canCancelEvent,
      'can_delete': final bool canDelete,
    }) {
      DateFormatter.parseApiTimestamp(createdAt);
      if (cancelledAt != null) DateFormatter.parseApiTimestamp(cancelledAt);
      DateFormatter.parseApiTimestamp(updatedAt);
      return EventDetail(
        id: id,
        title: title,
        imageUrl: imageUrl,
        status: EventStatus.fromJson(status),
        createdAt: createdAt,
        cancelledAt: cancelledAt,
        description: description,
        creator: CreatorModel.fromJson(creator),
        version: version,
        updatedAt: updatedAt,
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
    throw const FormatException('Invalid event detail.');
  }

  final int id;
  final String title;
  final String? imageUrl;
  final EventStatus status;
  final String createdAt;
  final String? cancelledAt;
  final String description;
  final CreatorModel creator;
  final int version;
  final String updatedAt;
  final List<ScheduleModel> schedules;
  final bool canEdit;
  final bool canCancelEvent;
  final bool canDelete;
}
