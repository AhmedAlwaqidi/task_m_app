# Implementation Plan: Project & Task Workflow Improvements

Target: a next agent implementing the described changes in this Flutter app.
Stack: Flutter (Dart ^3.14), Riverpod (`flutter_riverpod` ^3.0), `go_router` ^14.6.
Architecture: feature-first (`lib/features/<feature>/{data,domain,presentation}`), sealed state classes, `Result<T, Failure>` from `lib/core/error/error.dart`, shared widgets in `lib/core/widgets/`, theme in `lib/core/theme/`.

## Requirements covered

1. Project overflow (three-dots) menu: Rename, Archive, **Delete**.
2. Confirm dialog before **deleting a project** (menu and swipe).
3. Confirm dialog before **archiving a project**.
4. Tasks are created/edited on a **dedicated screen**, not an inline bottom sheet.
5. Task tile: **swipe right = edit**, **swipe left = delete with confirm dialog**.
6. Confirm dialog before **deleting a task**.

## Current state (verified)

| Area | File | Fact |
|---|---|---|
| Project tile | `lib/features/projects/presentation/screens/projects_screen.dart` | `Dismissible` `endToStart` calls `notifier.delete(project.id)` with **no confirm**; `PopupMenuButton<String>` has only `rename` and `archive` items; `archive` calls `notifier.toggleArchived(project)` directly with **no confirm**. |
| Task tile | `lib/features/tasks/presentation/screens/tasks_screen.dart` (`_TaskTile`) | `Dismissible` `endToStart` calls `notifier.delete(task.id)` with **no confirm**. |
| Create task | `lib/features/tasks/presentation/screens/tasks_screen.dart` (`_CreateTaskSheet`) | Private bottom sheet (title, description, priority) opened by FAB. |
| Task detail | `lib/features/tasks/presentation/screens/tasks_screen.dart` (`_TaskDetailSheet`) | Read-only, opened by tapping description; no edit action. |
| TasksNotifier | `lib/features/tasks/presentation/notifiers/tasks_notifier.dart` | Has `refresh`, `loadMore`, `applyFilters`, `create` (`Future<Failure?>`), `toggleDone`, `delete` (`Future<void>`, optimistic, silent on failure), `_replace`. **No `update` method.** |
| TaskRepository | `lib/features/tasks/domain/repositories/task_repository.dart` | `update(id, {title, description, status, priority, dueAt, projectId})` already exists and is wired through `task_repository_impl.dart` to a `PATCH` in `task_remote_data_source.dart`. |
| ProjectsNotifier | `lib/features/projects/presentation/notifiers/projects_notifier.dart` | `rename`, `toggleArchived`, `delete` all return `Future<Failure?>`. |
| Routes | `lib/core/router/routes.dart`, `lib/core/router/app_router.dart` | Flat top-level routes only: splash, login, register, tasks, projects, profile. Redirect only special-cases splash/login/register; authenticated users pass through other paths unchanged. |
| Dialogs | repo-wide | No `showDialog` / `AlertDialog` usage exists yet. |
| Dependencies | `pubspec.yaml` | **No `flutter_slidable`**. Only `Dismissible` is used. |

## Design decisions

- **No new dependency.** Use `Dismissible.confirmDismiss` for both confirm-on-delete and swipe-right-to-edit. `Dismissible` already in the tree; `confirmDismiss` returns `Future<bool?>` so returning `false` snaps the tile back.
  - Trade-off: `flutter_slidable` gives reveal-action buttons instead of full drag. Optional upgrade only if the user asks; not needed for the requirements.
- **Shared confirm dialog helper** in `lib/core/widgets/confirm_dialog.dart` exported via `widgets.dart`, so both features share one implementation and consistent styling (theme `colorScheme.error` for destructive confirm).
- **Keep guest/route guard intact**: new task form routes are top-level `GoRoute`s under `/tasks/...`; the existing redirect allows authenticated users through and sends unauthenticated users to `/login`.
- **Optimistic delete stays** in `TasksNotifier`; change its return type to `Future<Failure?>` so the UI can show a `SnackBar` on failure (mirrors `ProjectsNotifier.delete`).

---

## Step 1: Shared confirmation dialog

Create `lib/core/widgets/confirm_dialog.dart`:

```dart
import 'package:flutter/material.dart';

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                  foregroundColor: Theme.of(dialogContext).colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false; // barrier tap / back = cancel
}
```

- Export it from `lib/core/widgets/widgets.dart`.
- Done when: helper returns `false` on dismiss and `true` only on confirm.

## Step 2: Project overflow menu — add Delete + confirmations

File: `lib/features/projects/presentation/screens/projects_screen.dart`, in `_ProjectTile`.

1. Add a `'delete'` `PopupMenuItem` (red text, `Icons.delete_outline`) after the archive item.
2. Change the `onSelected` callback to `async` and route actions:
   - `rename` → existing `_showRenameSheet(context, ref, project)` (unchanged).
   - `archive`:
     - If `!project.isArchived`: `final ok = await showConfirmDialog(context, title: 'Archive project?', message: 'Archive "${project.name}"? You can restore it later.', confirmLabel: 'Archive');` and call `notifier.toggleArchived(project)` only when `ok`.
     - If `project.isArchived` (Unarchive): proceed directly, no confirm (not required; do not add friction).
   - `delete`:
     - `final ok = await showConfirmDialog(context, title: 'Delete project?', message: 'Delete "${project.name}"? This action cannot be undone.', confirmLabel: 'Delete', destructive: true);`
     - If `ok`: `final failure = await notifier.delete(project.id);` then on non-null failure show a `SnackBar` with the failure message. Check `context.mounted` after the await before using `context`.
3. Do not change the archive item's label/icon logic.

Done when: every menu action that mutates destructively asks first; cancel makes no API call.

## Step 3: Project swipe-to-delete with confirmation

Same file, `_ProjectTile`, `Dismissible`:

```dart
confirmDismiss: (_) async {
  final ok = await showConfirmDialog(
    context,
    title: 'Delete project?',
    message: 'Delete "${project.name}"? This action cannot be undone.',
    confirmLabel: 'Delete',
    destructive: true,
  );
  return ok;
},
onDismissed: (_) { ... delete + SnackBar on failure ... },
```

- Note: once `onDismissed` fires the item must be removed from the list (it is: notifier removes optimistically). If the API fails, `ProjectsNotifier.delete` already refreshes to restore the item.
- Keep `direction: DismissDirection.endToStart` (swipe left = delete) and the existing red background.

Done when: swiping left opens the confirm dialog; cancel snaps the tile back with no API call.

## Step 4: TasksNotifier — `update` and failure-aware `delete`

File: `lib/features/tasks/presentation/notifiers/tasks_notifier.dart`.

1. Change `delete` signature from `Future<void>` to `Future<Failure?>`:

```dart
Future<Failure?> delete(int id) async {
  final current = state;
  if (current is TasksLoaded) {
    state = current.copyWithTasks(
      current.tasks.where((t) => t.id != id).toList(),
    );
  }
  final result = await _repository.delete(id);
  return result.fold(
    onOk: (_) => null,
    onErr: (failure) async {
      await refresh();
      return failure;
    },
  );
}
```

2. Add `update` (uses `_replace` on success, refreshes on failure so list stays in sync):

```dart
Future<Failure?> update(
  int id, {
  String? title,
  String? description,
  TaskPriority? priority,
  DateTime? dueAt,
}) async {
  final result = await _repository.update(
    id,
    title: title,
    description: description,
    priority: priority,
    dueAt: dueAt,
  );
  return result.fold(
    onOk: (updated) {
      _replace(updated);
      return null;
    },
    onErr: (failure) async {
      await refresh();
      return failure;
    },
  );
}
```

3. Check whether a task-repository provider exists (`rg "taskRepositoryProvider" lib`) before writing the form screen; if one exists, the form can load a task by id on deep link.

Done when: `flutter analyze` passes and no other caller breaks (search for `.delete(` on the tasks notifier; the only usage is the task tile).

## Step 5: Task form screen (add / edit)

New file: `lib/features/tasks/presentation/screens/task_form_screen.dart`.

Widget: `TaskFormScreen extends ConsumerStatefulWidget` with optional `final Task? task` (null = create mode).

- Use `AppScaffold` with `AppBar(title: Text(task == null ? 'New task' : 'Edit task'))` (see `lib/core/widgets/app_scaffold.dart` for its parameters).
- Port the fields and validation from `_CreateTaskSheet` in `tasks_screen.dart`:
  - `_titleCtrl` — required, trimmed, non-empty validator.
  - `_descriptionCtrl` — optional, multi-line.
  - `_priority` — `TaskPriority`, same selector widget the sheet uses (reuse its chips/dropdown pattern exactly).
  - Pre-fill all controllers/selection from `widget.task` when editing.
- Optionally add a due-date picker (`showDatePicker`, allow clear) only if the create sheet already exposes `dueAt`; if it does not, keep parity and leave `dueAt` out (do not expand scope).
- Submit:
  - Create mode → `ref.read(tasksNotifierProvider.notifier).create(title: ..., description: ..., priority: ...)`, same as the sheet.
  - Edit mode → `notifier.update(task.id, title: ..., description: ..., priority: ...)`.
  - Show inline error text on failure (same `_error` pattern as the sheet), keep loading state on the button while awaiting, `if (!mounted) return;` after the await.
  - On success pop the screen (`context.pop()`), no need for a SnackBar (the list updates via the notifier).
- Layout: `SingleChildScrollView` + `Form` + padded `Column`, submit button in the form (e.g. at the bottom) using the shared `AppButton` widget (check `lib/core/widgets/app_button.dart`).

Done when: both create and edit save through the notifier and the list on `TasksScreen` reflects the change after pop.

## Step 6: Routing for the task form

Files: `lib/core/router/routes.dart`, `lib/core/router/app_router.dart`.

1. `routes.dart`:
   ```dart
   static const taskNew = '/tasks/new';
   static const taskEdit = '/tasks/:id/edit';
   static String taskEditPath(int id) => '/tasks/$id/edit';
   ```
2. `app_router.dart`: add two top-level `GoRoute`s:
   ```dart
   GoRoute(
     path: Routes.taskNew,
     builder: (context, state) => const TaskFormScreen(),
   ),
   GoRoute(
     path: Routes.taskEdit,
     builder: (context, state) => TaskFormScreen(
       taskId: int.tryParse(state.pathParameters['id'] ?? ''),
       task: state.extra is Task ? state.extra as Task : null,
     ),
   ),
   ```
   - If passing `task` via `extra` (from the tile) is null (deep link / reload), `TaskFormScreen` loads the task by id using the tasks repository provider; add a small loading state. Verify the provider name first (`rg "taskRepositoryProvider" lib`).
   - Alternative simpler approach if repository lookup is awkward: the edit route always receives the `Task` via `extra` and redirects to `/tasks` when `extra` is missing. Choose whichever the existing providers make cleanest.
3. The auth redirect in `app_router.dart` already passes authenticated users through unknown paths and sends unauthenticated users to `/login`; verify no change is needed by checking that `AuthAuthenticated` returns `null` for `/tasks/new` (it does: only `isSplash || isAuthRoute` redirects).

Done when: `context.push(Routes.taskNew)` and `context.push(Routes.taskEditPath(id), extra: task)` both open the form; unauthenticated deep link lands on login.

## Step 7: Replace the create bottom sheet with the screen

File: `lib/features/tasks/presentation/screens/tasks_screen.dart`.

1. FAB: `onPressed: () => context.push(Routes.taskNew)`; delete `_showCreateSheet` and `_CreateTaskSheet` + its state once `TaskFormScreen` reproduces them. Keep the import list clean.
2. `_TaskDetailSheet`: add an "Edit" action (e.g. `TextButton.icon(onPressed: () { Navigator.of(context).pop(); context.push(...); }, ...)`) — careful: pop the sheet first, then push using the parent screen's context; better pass an `onEdit` callback from `_showTaskDetail` that closes the sheet then pushes with the screen context. Keep the read-only detail behavior otherwise unchanged.
3. Check no other references to `_CreateTaskSheet` remain (`rg "_CreateTaskSheet|_showCreateSheet" lib test`).

Done when: the FAB opens the full screen; the detail sheet edit opens the same screen pre-filled.

## Step 8: Task tile — swipe right edits, swipe left deletes with confirm

File: `lib/features/tasks/presentation/screens/tasks_screen.dart`, `_TaskTile`.

```dart
Dismissible(
  key: ValueKey('task-${task.id}'),
  direction: DismissDirection.horizontal,
  background: /* startToEnd: edit affordance, e.g. primary color, Icons.edit_outlined, aligned left */,
  secondaryBackground: /* endToStart: error color, Icons.delete_outline, aligned right */,
  confirmDismiss: (direction) async {
    if (direction == DismissDirection.startToEnd) {
      context.push(Routes.taskEditPath(task.id), extra: task);
      return false; // never dismiss on edit swipe; tile snaps back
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
    final failure = await ref.read(tasksNotifierProvider.notifier).delete(task.id);
    if (failure != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.toString())));
    }
  },
  child: /* existing tile content unchanged */,
)
```

- `background` is shown for `startToEnd` swipes, `secondaryBackground` for `endToStart`; both must be provided when `direction: DismissDirection.horizontal` to avoid assertions.
- Swipe-left behavior previously used `endToStart` only; the new direction enables both. Keep the existing card/ListTile content as the child.
- Add the confirm helper via `widgets.dart`.

Done when: right swipe opens the edit screen and the tile stays; left swipe shows the confirm dialog; cancel keeps the task; confirm removes it and shows a SnackBar on API failure.

## Step 9: Tests & verification

- Run `flutter analyze` and `flutter test` (existing suites under `test/features/tasks`, `test/features/projects`, `test/e2e/app_flow_test.dart`; fakes in `test/fakes.dart`).
- Add/extend widget tests (follow existing test style):
  - Project menu: tap three-dots → Delete → dialog appears; Cancel makes no repository call; Delete calls `delete` and shows SnackBar on failure.
  - Project menu: Archive shows confirm; Cancel does not call `toggleArchived`.
  - Project swipe: `confirmDismiss` returns the dialog result.
  - Task tile: right swipe navigates to edit route; left swipe shows confirm; cancel keeps tile.
  - TaskFormScreen: create calls `create`; edit calls `update` with changed title/priority.
- Update `test/fakes.dart` only if a fake lacks a method used by new tests (the task repository fake already needs `update` — verify).

## Order of work (tickets)

1. `confirm_dialog.dart` helper + export.
2. Project menu: Delete item + confirm for delete and archive.
3. Project swipe confirm.
4. TasksNotifier `update` + `Future<Failure?>` delete.
5. `TaskFormScreen` (create + edit modes).
6. Routes `/tasks/new`, `/tasks/:id/edit`.
7. Wire FAB and detail-sheet Edit to the form; remove `_CreateTaskSheet`.
8. Task tile horizontal swipe (right = edit, left = delete + confirm).
9. Tests + `flutter analyze` + `flutter test`.

## Pitfalls

- `Dismissible` with `DismissDirection.horizontal` asserts if `secondaryBackground` is missing; provide both backgrounds.
- After any `await` in callbacks, guard `context` use with `context.mounted` (Flutter lint `use_build_context_synchronously`).
- `ProjectsNotifier.delete`/`toggleArchived` return `Future<Failure?>`; surface failures with `SnackBar`, do not swallow.
- Do not add `flutter_slidable`; keep zero new dependencies.
- Do not change archive/unarchive semantics beyond the confirm: archived state is toggled via `toggleArchived` and the tile shows line-through.
- Keep language and style of existing screens (`AppScaffold`, `AppButton`, `AppTextField` in `lib/core/widgets/`); reuse them in the form screen instead of raw Material widgets where possible.
