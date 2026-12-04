import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../registrations/data/models/registration_model.dart';

class ScheduleModel {
  const ScheduleModel({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.location,
    this.googlePlaceId,
    required this.capacity,
    required this.registeredCount,
    required this.remainingSlots,
    required this.status,
    this.myRegistration,
    required this.canRegister,
    required this.canCancelRegistration,
  });

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'date': final String date,
      'start_time': final String startTime,
      'end_time': final String endTime,
      'location': final String location,
      'capacity': final int capacity,
      'registered_count': final int registeredCount,
      'remaining_slots': final int remainingSlots,
      'status': final String status,
      'my_registration': final Map<String, dynamic>? myRegistration,
      'can_register': final bool canRegister,
      'can_cancel_registration': final bool canCancelRegistration,
    }) {
      DateFormatter.parseApiDate(date);
      DateFormatter.parseApiTime(startTime);
      DateFormatter.parseApiTime(endTime);
      final googlePlaceId = switch (json['google_place_id']) {
        null => null,
        final String id => id,
        _ => throw const FormatException('Invalid Google place ID.'),
      };
      return ScheduleModel(
        id: id,
        date: date,
        startTime: startTime,
        endTime: endTime,
        location: location,
        googlePlaceId: googlePlaceId,
        capacity: capacity,
        registeredCount: registeredCount,
        remainingSlots: remainingSlots,
        status: ScheduleStatus.fromJson(status),
        myRegistration: myRegistration == null
            ? null
            : RegistrationModel.fromJson(myRegistration),
        canRegister: canRegister,
        canCancelRegistration: canCancelRegistration,
      );
    }
    throw const FormatException('Invalid event schedule.');
  }

  final int id;
  final String date;
  final String startTime;
  final String endTime;
  final String location;
  final String? googlePlaceId;
  final int capacity;
  final int registeredCount;
  final int remainingSlots;
  final ScheduleStatus status;
  final RegistrationModel? myRegistration;
  final bool canRegister;
  final bool canCancelRegistration;
}
