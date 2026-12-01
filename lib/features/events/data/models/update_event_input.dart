import 'create_event_input.dart';
import 'event_image.dart';

final class UpdateEventInput {
  const UpdateEventInput({
    required this.version,
    this.title,
    this.description,
    this.schedules,
    this.cover,
    this.removeImage = false,
  });

  final int version;
  final String? title;
  final String? description;

  // Khi có thay đổi lịch, server nhận toàn bộ các buổi cần giữ và buổi mới.
  final List<UpdateScheduleInput>? schedules;
  final EventImage? cover;
  final bool removeImage;
}

final class UpdateScheduleInput {
  const UpdateScheduleInput({this.id, required this.values});

  final int? id;
  final CreateScheduleInput values;

  Map<String, Object> toJson() => {'id': ?id, ...values.toJson()};
}
