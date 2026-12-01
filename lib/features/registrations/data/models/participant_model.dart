import '../../../../core/utils/date_formatter.dart';

final class ParticipantModel {
  const ParticipantModel({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.email,
    required this.registeredAt,
  });

  factory ParticipantModel.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'user': {
        'id': final int userId,
        'full_name': final String fullName,
        'email': final String email,
      },
      'registered_at': final String registeredAt,
    }) {
      return ParticipantModel(
        id: id,
        userId: userId,
        fullName: fullName,
        email: email,
        registeredAt: DateFormatter.parseApiTimestamp(registeredAt),
      );
    }
    throw const FormatException('Invalid participant data.');
  }

  final int id;
  final int userId;
  final String fullName;
  final String email;
  final DateTime registeredAt;
}
