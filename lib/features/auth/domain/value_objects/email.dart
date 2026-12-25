import 'package:equatable/equatable.dart';

/// A validated email value object.
final class Email extends Equatable {
  const Email(this.value);

  final String value;

  bool get isValid {
    final pattern = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$');
    return pattern.hasMatch(value);
  }

  @override
  List<Object?> get props => [value];
}
