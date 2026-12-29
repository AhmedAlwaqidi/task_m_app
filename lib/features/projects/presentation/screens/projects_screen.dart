import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:task_m_app/core/router/routes.dart';
import 'package:task_m_app/core/widgets/widgets.dart';

import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../notifiers/projects_notifier.dart';

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  bool _showArchived = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(projectsNotifierProvider.notifier).refresh(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(projectsNotifierProvider);
    return AppScaffold(
      appBar: AppBar(
        title: _showArchived
            ? const Text('Archived Projects')
            : const Text('Projects'),
        actions: [
          IconButton(
            icon: Icon(_showArchived ? Icons.archive : Icons.archive_outlined),
            tooltip: 'Toggle archived',
            onPressed: () {
              setState(() => _showArchived = !_showArchived);
              ref
                  .read(projectsNotifierProvider.notifier)
                  .applyFilters(ProjectFilters(includeArchived: _showArchived));
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Profile',
            onPressed: () => context.push(Routes.profile),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateSheet,
        child: const Icon(Icons.add),
      ),
      body: switch (state) {
        ProjectsLoading() => const LoadingSkeleton(),
        ProjectsError(:final failure) => ErrorView(
          message: failure.message,
          onRetry: () => ref.read(projectsNotifierProvider.notifier).refresh(),
        ),
        ProjectsLoaded(:final projects) =>
          projects.isEmpty
              ? EmptyState(
                  title: (_showArchived
                      ? 'No archived projects'
                      : 'No projects yet'),
                  message: (_showArchived
                      ? 'The archived projects well be listed here'
                      : 'Tap + to create a project and organize your tasks.'),
                  icon: Icons.folder_outlined,
                )
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(projectsNotifierProvider.notifier).refresh(),
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: projects.length,
                    itemBuilder: (context, index) =>
                        _ProjectTile(project: projects[index]),
                  ),
                ),
      },
    );
  }

  void _showCreateSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ProjectFormSheet(),
    );
  }
}

class _ProjectTile extends ConsumerWidget {
  const _ProjectTile({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notifier = ref.read(projectsNotifierProvider.notifier);
    return Dismissible(
      key: ValueKey('project-${project.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final ok = await showConfirmDialog(
          context,
          title: 'Delete project?',
          message: 'Delete "${project.name}"? This action cannot be undone.',
          confirmLabel: 'Delete',
          destructive: true,
        );
        if (!ok) {
          return false;
        }
        final failure = await notifier.delete(project.id);
        if (failure != null && context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message)));
        }
        return ok;
      },
      child: ListTile(
        onTap: () =>
            context.push(Routes.projectTasksPath(project.id), extra: project),
        leading: CircleAvatar(
          backgroundColor: _projectColor(project.color),
          radius: 14,
        ),
        title: Text(
          project.name,
          style: project.isArchived
              ? theme.textTheme.bodyLarge?.copyWith(
                  decoration: TextDecoration.lineThrough,
                )
              : null,
        ),
        subtitle: Text('${project.tasksCount} tasks'),
        trailing: PopupMenuButton<String>(
          onSelected: (action) async {
            if (action == 'rename') {
              _showRenameSheet(context, ref, project);
            } else if (action == 'archive') {
              if (project.isArchived) {
                await notifier.toggleArchived(project);
                return;
              }
              final ok = await showConfirmDialog(
                context,
                title: 'Archive project?',
                message: 'Archive "${project.name}"? You can restore it later.',
                confirmLabel: 'Archive',
              );
              if (!ok) {
                return;
              }
              await notifier.toggleArchived(project);
            } else if (action == 'delete') {
              final ok = await showConfirmDialog(
                context,
                title: 'Delete project?',
                message:
                    'Delete "${project.name}"? This action cannot be undone.',
                confirmLabel: 'Delete',
                destructive: true,
              );
              if (!ok) {
                return;
              }
              final failure = await notifier.delete(project.id);
              if (failure != null && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(failure.message)));
              }
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'rename',
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Rename'),
              ),
            ),
            PopupMenuItem(
              value: 'archive',
              child: ListTile(
                leading: Icon(
                  project.isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                ),
                title: Text(project.isArchived ? 'Unarchive' : 'Archive'),
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: ListTile(
                leading: Icon(Icons.delete_outline, color: Colors.red),
                title: Text('Delete', style: TextStyle(color: Colors.red)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _projectColor(String hex) {
    final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    if (value == null) {
      return Colors.blue;
    }
    return Color(0xFF000000 | value);
  }

  void _showRenameSheet(BuildContext context, WidgetRef ref, Project project) {
    final controller = TextEditingController(text: project.name);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Rename project',
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: controller,
              onChanged: (_) {},
              label: 'Name',
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Save',
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) {
                  return;
                }
                final failure = await ref
                    .read(projectsNotifierProvider.notifier)
                    .rename(project.id, name);
                if (!sheetContext.mounted) {
                  return;
                }
                if (failure == null) {
                  Navigator.of(sheetContext).pop();
                } else {
                  ScaffoldMessenger.of(sheetContext)
                      .showSnackBar(SnackBar(content: Text(failure.message)));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectFormSheet extends ConsumerStatefulWidget {
  const _ProjectFormSheet();

  @override
  ConsumerState<_ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends ConsumerState<_ProjectFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  String _color = '#3B82F6';
  bool _isLoading = false;
  String? _error;

  static const _palette = [
    '#3B82F6',
    '#EF4444',
    '#10B981',
    '#F59E0B',
    '#8B5CF6',
    '#EC4899',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final failure = await ref
        .read(projectsNotifierProvider.notifier)
        .create(name: _nameCtrl.text.trim(), color: _color);
    if (!mounted) {
      return;
    }
    if (failure == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isLoading = false;
      _error = failure.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New project', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            AppTextField(
              controller: _nameCtrl,
              onChanged: (_) {},
              label: 'Name',
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final color in _palette)
                  GestureDetector(
                    onTap: () => setState(() => _color = color),
                    child: CircleAvatar(
                      radius: _color == color ? 18 : 14,
                      backgroundColor: Color(
                        0xFF000000 | int.parse(color.substring(1), radix: 16),
                      ),
                      child: _color == color
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            AppButton(
              label: 'Create',
              isLoading: _isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
