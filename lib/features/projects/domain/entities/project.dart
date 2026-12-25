import 'package:equatable/equatable.dart';

class Project extends Equatable {
  const Project({
    required this.id,
    required this.name,
    required this.color,
    required this.isArchived,
    required this.tasksCount,
    this.createdAt,
    this.updatedAt,
  });

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'] as int,
      name: json['name'] as String,
      color: json['color'] as String? ?? '#3B82F6',
      isArchived: json['is_archived'] as bool? ?? false,
      tasksCount: json['tasks_count'] as int? ?? 0,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  final int id;
  final String name;
  final String color;
  final bool isArchived;
  final int tasksCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toUtc();

  @override
  List<Object?> get props => [
    id,
    name,
    color,
    isArchived,
    tasksCount,
    createdAt,
    updatedAt,
  ];
}
