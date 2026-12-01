import '../../../../core/constants/app_enums.dart';
import '../../../../core/utils/date_formatter.dart';

class RegistrationModel {
  const RegistrationModel({
    required this.id,
    required this.scheduleId,
    required this.status,
    required this.registeredAt,
    this.cancelledAt,
  });

  factory RegistrationModel.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'schedule_id': final int scheduleId,
      'status': final String status,
      'registered_at': final String registeredAt,
      'cancelled_at': final String? cancelledAt,
    }) {
      DateFormatter.parseApiTimestamp(registeredAt);
      if (cancelledAt != null) DateFormatter.parseApiTimestamp(cancelledAt);
      return RegistrationModel(
        id: id,
        scheduleId: scheduleId,
        status: RegistrationStatus.fromJson(status),
        registeredAt: registeredAt,
        cancelledAt: cancelledAt,
      );
    }
    throw const FormatException('Invalid registration.');
  }

  final int id;
  final int scheduleId;
  final RegistrationStatus status;
  final String registeredAt;
  final String? cancelledAt;
}
