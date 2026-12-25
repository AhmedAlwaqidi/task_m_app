import 'package:equatable/equatable.dart';

/// A lightweight project reference embedded in a task payload.
final class ProjectRef extends Equatable {
  const ProjectRef({required this.id, required this.name, required this.color});

  final int id;
  final String name;
  final String color;

  factory ProjectRef.fromJson(Map<String, dynamic> json) {
    return ProjectRef(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      color: json['color'] as String,
    );
  }

  @override
  List<Object?> get props => [id, name, color];
}
