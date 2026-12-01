import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/date_formatter.dart';
import 'representative_schedule.dart';

export 'representative_schedule.dart';

class EventSummary {
  const EventSummary({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.status,
    required this.createdAt,
    this.cancelledAt,
    required this.representativeSchedule,
  });

  factory EventSummary.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'title': final String title,
      'image_url': final String? imageUrl,
      'status': final String status,
      'created_at': final String createdAt,
      'cancelled_at': final String? cancelledAt,
      'representative_schedule': final Map<String, dynamic> schedule,
    }) {
      DateFormatter.parseApiTimestamp(createdAt);
      if (cancelledAt != null) DateFormatter.parseApiTimestamp(cancelledAt);
      return EventSummary(
        id: id,
        title: title,
        imageUrl: imageUrl,
        status: EventStatus.fromJson(status),
        createdAt: createdAt,
        cancelledAt: cancelledAt,
        representativeSchedule: RepresentativeSchedule.fromJson(schedule),
      );
    }
    throw const FormatException('Invalid event summary.');
  }

  final int id;
  final String title;
  final String? imageUrl;
  final EventStatus status;
  final String createdAt;
  final String? cancelledAt;
  final RepresentativeSchedule representativeSchedule;
}
