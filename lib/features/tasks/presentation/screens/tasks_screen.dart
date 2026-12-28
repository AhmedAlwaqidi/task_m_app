import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:task_m_app/core/router/routes.dart';
import 'package:task_m_app/core/widgets/widgets.dart';

import '../../domain/entities/project_ref.dart';
import '../../domain/entities/task.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/repositories/task_repository.dart';
import '../notifiers/tasks_notifier.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key, this.projectId, this.projectName});

  final int? projectId;
  final String? projectName;

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final notifier = ref.read(tasksNotifierProvider.notifier);
      notifier.applyFilters(TaskFilters(projectId: widget.projectId));
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tasksNotifierProvider);
    final isScoped = widget.projectId != null;
    return AppScaffold(
      appBar: AppBar(
        title: Text(widget.projectName ?? 'Tasks'),
        actions: [
          if (!isScoped)
            IconButton(
              icon: const Icon(Icons.folder_outlined),
              tooltip: 'Projects',
              onPressed: () => context.push(Routes.projects),
            ),
          if (!isScoped)
            IconButton(
              icon: const Icon(Icons.person_outline),
              tooltip: 'Profile',
              onPressed: () => context.go(Routes.profile),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(
          Routes.taskNew,
          extra: widget.projectId,
        ),
        child: const Icon(Icons.add),
      ),
      body: switch (state) {
        TasksLoading() => const LoadingSkeleton(),
        TasksError(:final failure) => ErrorView(
          message: failure.message,
          onRetry: () => ref.read(tasksNotifierProvider.notifier).refresh(),
        ),
        TasksLoaded(:final tasks) =>
          tasks.isEmpty
              ? const EmptyState(
                  title: 'No tasks yet',
                  message: 'Tap + to create your first task.',
                  icon: Icons.check_circle_outline,
                )
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(tasksNotifierProvider.notifier).refresh(),
                  child: _TaskList(tasks: tasks),
                ),
      },
    );
  }
}

class _TaskList extends ConsumerStatefulWidget {
  const _TaskList({required this.tasks});

  final List<Task> tasks;

  @override
  ConsumerState<_TaskList> createState() => _TaskListState();
}

class _TaskListState extends ConsumerState<_TaskList> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(tasksNotifierProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = widget.tasks;
    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: tasks.length,
      itemBuilder: (context, index) => _TaskTile(task: tasks[index]),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  const _TaskTile({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notifier = ref.read(tasksNotifierProvider.notifier);
    return Dismissible(
      key: ValueKey('task-${task.id}'),
      // Required alongside secondaryBackground so both swipe directions fire.
      // ignore: avoid_redundant_argument_values
      direction: DismissDirection.horizontal,
      background: Container(
        color: theme.colorScheme.primary,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        child: const Icon(Icons.edit_outlined, color: Colors.white),
      ),
      secondaryBackground: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await context.push(Routes.taskEditPath(task.id), extra: task);
          return false;
        }
        return showConfirmDialog(
          context,
          title: 'Delete task?',
          message: 'Delete "${task.title}"? This action cannot be undone.',
          confirmLabel: 'Delete',
          destructive: true,
        );
      },
      onDismissed: (_) async {
        final failure = await notifier.delete(task.id);
        if (failure != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(failure.message)),
          );
        }
      },
      child: CheckboxListTile(
        value: task.isDone,
        onChanged: (_) => notifier.toggleDone(task),
        title: Text(
          task.title,
          style: task.isDone
              ? theme.textTheme.bodyLarge?.copyWith(
                  decoration: TextDecoration.lineThrough,
                )
              : null,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_hasDescription) ...[
              _DescriptionPreview(task: task),
              const SizedBox(height: 6),
            ],
            Row(
              children: [
                _PriorityChip(priority: task.priority),
                if (task.project != null) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: _projectColor(task.project!),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      task.project!.name,
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasDescription {
    final description = task.description?.trim();
    return description != null && description.isNotEmpty;
  }

  Color _projectColor(ProjectRef project) {
    final hex = project.color.replaceFirst('#', '');
    final value = int.tryParse(hex, radix: 16);
    if (value == null) {
      return Colors.blue;
    }
    return Color(0xFF000000 | value);
  }
}

/// Two-line preview of a task's description; tapping opens the full text.
class _DescriptionPreview extends StatelessWidget {
  const _DescriptionPreview({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () => _showTaskDetail(context, task),
      child: Text(
        task.description!.trim(),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: task.isDone
              ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7)
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

Future<void> _showTaskDetail(BuildContext context, Task task) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TaskDetailSheet(
      task: task,
      onEdit: () {
        Navigator.of(context).pop();
        context.push(Routes.taskEditPath(task.id), extra: task);
      },
    ),
  );
}

class _TaskDetailSheet extends StatelessWidget {
  const _TaskDetailSheet({required this.task, required this.onEdit});

  final Task task;
  final void Function() onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = task.description?.trim();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      task.title,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _PriorityChip(priority: task.priority),
                  const SizedBox(width: 8),
                  Text(
                    task.isDone ? 'Done' : task.status.value,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SelectableText(
                description == null || description.isEmpty
                    ? 'No description'
                    : description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: description == null || description.isEmpty
                      ? theme.colorScheme.onSurfaceVariant
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = priority == TaskPriority.high
        ? Colors.red
        : priority == TaskPriority.medium
        ? Colors.orange
        : Colors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        priority.value,
        style: theme.textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}
