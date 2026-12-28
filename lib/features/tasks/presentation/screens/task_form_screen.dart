import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:task_m_app/core/error/error.dart';
import 'package:task_m_app/core/widgets/widgets.dart';

import 'package:task_m_app/features/projects/domain/entities/project.dart';
import 'package:task_m_app/features/projects/presentation/notifiers/projects_notifier.dart';

import '../../domain/entities/task.dart';
import '../../domain/entities/task_priority.dart';
import '../notifiers/tasks_notifier.dart';
import '../providers/task_providers.dart';

class TaskFormScreen extends ConsumerStatefulWidget {
  const TaskFormScreen({super.key, this.taskId, this.task, this.projectId});

  final int? taskId;
  final Task? task;
  final int? projectId;

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  TaskPriority _priority = TaskPriority.medium;
  int? _projectId;
  bool _isLoading = false;
  bool _loadingTask = false;
  String? _error;

  Task? _task;

  @override
  void initState() {
    super.initState();
    final provided = widget.task;
    if (provided != null) {
      _task = provided;
    }
    _projectId = _task?.project?.id ?? widget.projectId;
    _fillFromTask(provided);
    if (provided == null && widget.taskId != null) {
      _loadTask(widget.taskId!);
    }
    Future.microtask(() {
      if (ref.read(projectsNotifierProvider) is! ProjectsLoaded) {
        ref.read(projectsNotifierProvider.notifier).refresh();
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTask(int id) async {
    setState(() => _loadingTask = true);
    final result = await ref.read(taskRepositoryProvider).get(id);
    if (!mounted) {
      return;
    }
    setState(() => _loadingTask = false);
    result.fold(
      onOk: (task) {
        setState(() => _task = task);
        _fillFromTask(task);
      },
      onErr: (failure) => setState(() => _error = failure.message),
    );
  }

  void _fillFromTask(Task? task) {
    if (task == null) {
      return;
    }
    _titleCtrl.text = task.title;
    _descriptionCtrl.text = task.description ?? '';
    _priority = task.priority;
    _projectId = task.project?.id;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    if (_projectId == null) {
      setState(() => _error = 'Select a project');
      return;
    }
    final description = _descriptionCtrl.text.trim();
    final notifier = ref.read(tasksNotifierProvider.notifier);
    final failure = _task == null
        ? await notifier.create(
            title: _titleCtrl.text.trim(),
            description: description.isEmpty ? null : description,
            priority: _priority,
            projectId: _projectId,
          )
        : await notifier.update(
            _task!.id,
            title: _titleCtrl.text.trim(),
            description: description.isEmpty ? null : description,
            priority: _priority,
            projectId: _projectId,
          );
    if (!mounted) {
      return;
    }
    if (failure == null) {
      context.pop();
      return;
    }
    setState(() {
      _isLoading = false;
      _error = failure.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectsState = ref.watch(projectsNotifierProvider);
    final projects = projectsState is ProjectsLoaded
        ? projectsState.projects
        : const <Project>[];
    return AppScaffold(
      appBar: AppBar(
        title: Text(_task == null ? 'New task' : 'Edit task'),
      ),
      body: _loadingTask
          ? const LoadingSkeleton()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _titleCtrl,
                      onChanged: (_) {},
                      label: 'Title',
                      validator: (v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'Title is required'
                              : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _descriptionCtrl,
                      onChanged: (_) {},
                      label: 'Description (optional)',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    // DropdownButtonFormField<int>(
                    //   value: _projectId != null &&
                    //           projects.any((p) => p.id == _projectId)
                    //       ? _projectId
                    //       : null,
                    //   decoration: const InputDecoration(
                    //     labelText: 'Project',
                    //   ),
                    //   items: [
                    //     for (final project in projects)
                    //       DropdownMenuItem(
                    //         value: project.id,
                    //         child: Text(project.name),
                    //       ),
                    //   ],
                    //   onChanged: (value) => setState(() => _projectId = value),
                    //   validator: (value) =>
                    //       value == null ? 'Select a project' : null,
                    // ),
                    const SizedBox(height: 12),
                    SegmentedButton<TaskPriority>(
                      segments: [
                        for (final p in TaskPriority.values)
                          ButtonSegment(value: p, label: Text(p.value)),
                      ],
                      selected: {_priority},
                      onSelectionChanged: (selection) =>
                          setState(() => _priority = selection.first),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 16),
                    AppButton(
                      label: _task == null ? 'Create' : 'Save',
                      isLoading: _isLoading,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
