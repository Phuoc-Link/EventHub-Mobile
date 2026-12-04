import '../../../core/utils/date_formatter.dart';

enum NotificationType {
  scheduleRegistered,
  eventCancelled,
  scheduleUpdated,
  unknown,
}

final class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.message,
    required this.createdAt,
    this.scheduleId,
    this.eventId,
    this.readAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'type': final String type,
      'message': final String message,
      'created_at': final String createdAt,
      'read_at': final String? readAt,
      'schedule_id': final int? scheduleId,
      'event_id': final int? eventId,
    }) {
      return NotificationItem(
        id: id,
        type: switch (type) {
          'schedule_registered' => NotificationType.scheduleRegistered,
          'event_cancelled' => NotificationType.eventCancelled,
          'schedule_updated' => NotificationType.scheduleUpdated,
          _ => NotificationType.unknown,
        },
        message: message,
        createdAt: DateFormatter.parseApiTimestamp(createdAt),
        readAt: readAt == null ? null : DateFormatter.parseApiTimestamp(readAt),
        scheduleId: scheduleId,
        eventId: eventId,
      );
    }
    throw const FormatException('Invalid notification data.');
  }

  final int id;
  final NotificationType type;
  final String message;
  final int? scheduleId;
  final int? eventId;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  String? get schedulePath {
    final canOpen =
        type == NotificationType.scheduleRegistered ||
        type == NotificationType.scheduleUpdated;
    if (!canOpen || scheduleId == null || eventId == null) return null;
    return '/events/$eventId?schedule=$scheduleId';
  }
}
