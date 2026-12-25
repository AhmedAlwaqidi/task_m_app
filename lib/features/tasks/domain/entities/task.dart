import 'package:equatable/equatable.dart';

import 'project_ref.dart';
import 'task_priority.dart';
import 'task_status.dart';

/// A task belonging to the authenticated user.
final class Task extends Equatable {
  const Task({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueAt,
    this.completedAt,
    this.project,
  });

  final int id;
  final String title;
  final String? description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? dueAt;
  final DateTime? completedAt;

  /// The project this task belongs to, or null for an unassigned task.
  final ProjectRef? project;

  bool get isDone => status == TaskStatus.done;

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String,
      description: json['description'] as String?,
      status: TaskStatus.fromString(json['status'] as String),
      priority: TaskPriority.fromString(json['priority'] as String),
      dueAt: _parseDate(json['due_at']),
      completedAt: _parseDate(json['completed_at']),
      project: json['project'] == null
          ? null
          : ProjectRef.fromJson(json['project'] as Map<String, dynamic>),
    );
  }

  static DateTime? _parseDate(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toUtc();

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    status,
    priority,
    dueAt,
    completedAt,
    project,
  ];
}
