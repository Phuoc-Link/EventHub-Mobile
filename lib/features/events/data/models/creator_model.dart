class CreatorModel {
  const CreatorModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.avatarUrl,
  });

  factory CreatorModel.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': final int id,
      'full_name': final String fullName,
      'email': final String email,
      'avatar_url': final String? avatarUrl,
    }) {
      return CreatorModel(
        id: id,
        fullName: fullName,
        email: email,
        avatarUrl: avatarUrl,
      );
    }
    throw const FormatException('Invalid event creator.');
  }

  final int id;
  final String fullName;
  final String email;
  final String? avatarUrl;
}
