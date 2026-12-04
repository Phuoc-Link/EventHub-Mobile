import 'event_image.dart';

final class CreateEventInput {
  const CreateEventInput({
    required this.title,
    required this.description,
    required this.schedules,
    this.cover,
  });

  final String title;
  final String description;
  final List<CreateScheduleInput> schedules;
  final EventImage? cover;
}

final class CreateScheduleInput {
  const CreateScheduleInput({
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.location,
    this.googlePlaceId,
    required this.capacity,
  });

  final String date;
  final String startTime;
  final String endTime;
  final String location;
  final String? googlePlaceId;
  final int capacity;

  Map<String, Object> toJson() => {
    'date': date,
    'start_time': startTime,
    'end_time': endTime,
    'location': location,
    'google_place_id': ?googlePlaceId,
    'capacity': capacity,
  };
}
