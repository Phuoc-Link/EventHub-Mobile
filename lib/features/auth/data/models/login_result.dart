import 'user_model.dart';

class LoginResult {
  const LoginResult({
    required this.token,
    required this.tokenType,
    required this.expiresAt,
    required this.user,
  });

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'token': final String token,
        'token_type': 'Bearer',
        'expires_at': final String expiresAt,
        'user': final Map<String, dynamic> user,
      }
          when token.isNotEmpty =>
        LoginResult(
          token: token,
          tokenType: 'Bearer',
          expiresAt: expiresAt,
          user: UserModel.fromJson(user),
        ),
      _ => throw const FormatException('Invalid sign-in data.'),
    };
  }

  final String token;
  final String tokenType;
  final String expiresAt;
  final UserModel user;
}
