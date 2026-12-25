import '../../domain/entities/user.dart';

/// Maps the API user payload to the domain [User] entity.
final class UserDto {
  const UserDto(this.user);

  final User user;

  static UserDto fromJson(Map<String, dynamic> json) {
    return UserDto(User.fromJson(json));
  }

  Map<String, dynamic> toJson() => user.toJson();
}
