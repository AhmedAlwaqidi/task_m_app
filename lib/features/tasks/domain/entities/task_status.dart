import 'package:equatable/equatable.dart';

/// The workflow status of a task, matching the backend enum.
final class TaskStatus extends Equatable {
  const TaskStatus._(this.value);

  final String value;

  static const todo = TaskStatus._('todo');
  static const inProgress = TaskStatus._('in_progress');
  static const done = TaskStatus._('done');

  static const values = [todo, inProgress, done];

  factory TaskStatus.fromString(String value) {
    for (final status in values) {
      if (status.value == value) {
        return status;
      }
    }
    throw ArgumentError.value(value, 'status', 'Unknown task status');
  }

  @override
  String toString() => value;

  @override
  List<Object?> get props => [value];
}
