class UserModel {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.avatarUrl,
    this.address,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return switch ((
      json['id'],
      json['full_name'],
      json['email'],
      json['role'],
      json['avatar_url'],
      json['address'],
    )) {
      (
        final int id,
        final String fullName,
        final String email,
        final String role,
        final String? avatarUrl,
        final String? address,
      ) =>
        UserModel(
          id: id,
          fullName: fullName,
          email: email,
          role: role,
          avatarUrl: avatarUrl,
          address: address,
        ),
      _ => throw const FormatException('Invalid account data.'),
    };
  }

  final int id;
  final String fullName;
  final String email;
  final String role;
  final String? avatarUrl;
  final String? address;
}
