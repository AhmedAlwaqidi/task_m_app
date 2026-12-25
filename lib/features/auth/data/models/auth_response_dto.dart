import '../../domain/entities/user.dart';

/// The auth response: { token, user: { id, name, email } }.
final class AuthResponseDto {
  const AuthResponseDto({required this.token, required this.user});

  final String token;
  final User user;

  factory AuthResponseDto.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'] as Map<String, dynamic>? ?? const {};
    return AuthResponseDto(
      token: json['token'] as String? ?? '',
      user: userJson.isNotEmpty
          ? User.fromJson(userJson)
          : const User(id: 0, name: '', email: ''),
    );
  }
}
