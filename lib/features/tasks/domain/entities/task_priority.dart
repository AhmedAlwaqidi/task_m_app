import 'package:equatable/equatable.dart';

/// The priority of a task, matching the backend enum.
final class TaskPriority extends Equatable {
  const TaskPriority._(this.value);

  final String value;

  static const low = TaskPriority._('low');
  static const medium = TaskPriority._('medium');
  static const high = TaskPriority._('high');

  static const values = [low, medium, high];

  factory TaskPriority.fromString(String value) {
    for (final priority in values) {
      if (priority.value == value) {
        return priority;
      }
    }
    throw ArgumentError.value(value, 'priority', 'Unknown task priority');
  }

  @override
  String toString() => value;

  @override
  List<Object?> get props => [value];
}
