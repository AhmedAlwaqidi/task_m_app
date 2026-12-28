# Implementation Plan: Projects-First Task Workflow

Target: Flutter app root `lib/` (after commit 383108a, branch `fix/project-task-workflow`)
Stack: Flutter, Riverpod 3 (`Notifier` state classes), go_router 14.6
Architecture: feature-first `lib/features/<feature>/{data,domain,presentation}`, `Result<T, Failure>` (`lib/core/error/error.dart`), shared widgets in `lib/core/widgets/`, routes in `lib/core/router/`.

Scope: a follow-up to `docs/TASK_WORKFLOW_IMPLEMENTATION_PLAN.md` (items 1–3 are done and committed). This plan closes the gap between the current app and this required flow:

> user opens the app → first page shows a projects list → user adds a new project → after creating the project, user opens the tasks list for that project → user adds a new task in that project.
> **Every task in the app must belong to a project.**

## Current state (verified in code)

| Area | File | Fact |
|---|---|---|
| Post-login landing | `lib/core/router/app_router.dart` | Redirect sends `AuthAuthenticated` on splash/auth routes to `Routes.tasks` (`/tasks`), not `/projects`. |
| Routes | `lib/core/router/routes.dart` | Only `/tasks`, `/tasks/new`, `/tasks/:id/edit`, `/projects`, `/profile`. No project-scoped route such as `/projects/:id/tasks`. |
| Projects list | `lib/features/projects/presentation/screens/projects_screen.dart` | `_ProjectTile` has no `onTap`; tapping a project does nothing. `ProjectsScreen` has `_showArchived`, FAB → `_showCreateSheet()`, `_ProjectTile` delete via `Dismissible.confirmDismiss` → `showConfirmDialog`. |
| Tasks list | `lib/features/tasks/presentation/screens/tasks_screen.dart` | `TasksScreen` takes no parameters, shows all tasks, `initState` calls `tasksNotifierProvider.notifier.refresh()`. FAB → `context.push(Routes.taskNew)` with no project. |
| Task form | `lib/features/tasks/presentation/screens/task_form_screen.dart` | `TaskFormScreen({this.taskId, this.task})`. Fields: title, description, priority. No project picker. `_submit` calls `notifier.create(title:, description:, priority:)` without `projectId`; update passes no project. |
| Tasks notifier | `lib/features/tasks/presentation/notifiers/tasks_notifier.dart` | Shared (non-family) notifier holding `_filters`. `create(... int? projectId)` already accepts and forwards `projectId`. `update(int id, {title, description, priority, dueAt})` does NOT accept `projectId`. `applyFilters(TaskFilters)` sets `_filters` and refreshes. `delete` is optimistic. |
| Filters / repo | `lib/features/tasks/domain/repositories/task_repository.dart` | `TaskFilters({status, priority, projectId, search})`, `toQuery()` emits `project_id` (0 = tasks with no project), `copyWith(..., clearProjectId)`. `TaskRepository.create/update` already accept `projectId`. |
| Task entity | `lib/features/tasks/domain/entities/task.dart`, `project_ref.dart` | `Task.project` is `ProjectRef?` (nullable = unassigned). `ProjectRef({id, name, color})`. |
| Providers | `lib/features/tasks/presentation/providers/task_providers.dart`, `lib/features/projects/presentation/providers/project_providers.dart` | `taskRepositoryProvider`, `projectRepositoryProvider` available. |

## Design decisions

- **Projects-first landing**: change the authenticated redirect in `app_router.dart` from `Routes.tasks` to `Routes.projects`. After login/register and cold start with a session the user lands on Projects. Trade-off: existing users' habit of landing on Tasks changes; acceptable per requirement.
- **Project-scoped route**: add `Routes.projectTasks = '/projects/:id/tasks'` and `projectTasksPath(int id)`. The tile passes the `Project` object via `state.extra` so the AppBar can show the project name without an extra fetch; if `extra` is null (deep link) resolve name from `projectsNotifierProvider` state or show "Tasks" and load the project by id. Trade-off: `extra` is not restorable by go_router state restoration; fallback path covers it.
- **Scoped task list**: `TasksScreen` becomes `TasksScreen({int? projectId, String? projectName})`. When `projectId != null` it calls `applyFilters(TaskFilters(projectId: projectId))` instead of `refresh()`, sets AppBar title to the project name, and FAB pushes the task form with `projectId`. Because `tasksNotifierProvider` is a shared singleton, reset the filter when leaving (or pass `projectId` on every push) so the top-level `/tasks` route is not left filtered. Recommended: keep one notifier and always call `applyFilters` in `initState`/`didUpdateWidget` with the route's scope (`TaskFilters(projectId: projectId)` for project route, `TaskFilters()` for global route). Trade-off: global `/tasks` route remains as an "all tasks" view; if the product wants tasks only reachable through a project, delete the global route in a later step.
- **Project picker on the task form**: add a required `DropdownButtonFormField<int>` (project list from `projectsNotifierProvider`, loading/error states handled) with an initial value: `_task?.project?.id` for edit, incoming `projectId` param for create from a project screen, otherwise null (forces explicit choice).
- **Every task has a project**: enforce at the UI layer (picker required, validation error if null) and at the notifier layer (`create` requires `projectId`, `update` accepts `projectId` and forwards to repository). Keep `Task.project` nullable in the entity for tolerance of legacy payloads, but treat `project == null` as invalid in the form and reject submit. Data layer already blocks nothing; do not add client-only hard failure on parse. Trade-off: backend may still return unassigned legacy tasks; show them under global `/tasks` and require a project when edited.
- **Reuse existing plumbing**: `TaskFilters.projectId`, `TasksNotifier.create(projectId:)`, `TaskRepository.update(projectId:)` already exist. Only UI wiring plus `TasksNotifier.update(projectId:)` are missing.

---

## Step 1: Add project-scoped route

File: `lib/core/router/routes.dart`
- Add `static const projectTasks = '/projects/:id/tasks';`
- Add `static String projectTasksPath(int id) => '/projects/$id/tasks';`

File: `lib/core/router/app_router.dart`
- Change authenticated redirect target from `Routes.tasks` to `Routes.projects`.
- Add `GoRoute` for `Routes.projectTasks` → `TasksScreen(projectId: int.tryParse(state.pathParameters['id'] ?? ''), projectName: state.extra is Project ? (state.extra as Project).name : null)`. Import the `Project` entity.
- Keep `/tasks`, `/tasks/new`, `/tasks/:id/edit` routes.

## Step 2: Make project tiles open the project's task list

File: `lib/features/projects/presentation/screens/projects_screen.dart`
- In `_ProjectTile`, wrap the tile body in `InkWell`/`ListTile` with `onTap: () => context.push(Routes.projectTasksPath(project.id), extra: project)`. Keep the existing `Dismissible` delete/confirm behavior intact.

## Step 3: Project-scoped tasks screen

File: `lib/features/tasks/presentation/screens/tasks_screen.dart`
- Add optional constructor fields `final int? projectId; final String? projectName;`.
- In `initState`, instead of unconditional `refresh()`: if `projectId != null` call `applyFilters(TaskFilters(projectId: projectId))`, else `applyFilters(const TaskFilters())` (or `refresh()`), so navigating between project and global views always re-scopes.
- AppBar title: `projectName ?? 'Tasks'`. Add a back arrow automatically via `context.push` (go_router provides it) — no extra code.
- FAB: `context.push(Routes.taskNew, extra: {'projectId': projectId})` or a typed extra object; pass `projectId` into `TaskFormScreen`.
- Empty state stays 'No tasks yet'; optionally mention the project name in the subtitle.
- Do not show the projects folder action when already scoped (optional polish; keep it if navigation back to all projects is wanted).

## Step 4: Task form with required project picker

File: `lib/features/tasks/presentation/screens/task_form_screen.dart`
- Add constructor params `final int? projectId;` (incoming scope for create).
- Add `int? _projectId` state initialized from `_task?.project?.id ?? widget.projectId`.
- Fetch projects: `ref.watch(projectsNotifierProvider)`; for the dropdown use `ProjectsLoaded.projects` (active, non-archived by default).
- Render `DropdownButtonFormField<int>` with label 'Project' above/below priority; `value: _projectId`; `onChanged: (v) => setState(() => _projectId = v)`; validator or explicit check in `_submit`: if `_projectId == null` set `_error = 'Select a project'` and return.
- `_submit` create: `notifier.create(title:, description:, priority:, projectId: _projectId)`.
- `_submit` update: `notifier.update(_task!.id, title:, description:, priority:, projectId: _projectId)`.
- `_fillFromTask`: also set `_projectId = _task.project?.id`.
- On success keep `context.pop()`; the project tasks screen's notifier should refresh on return (see Step 5).

File: `lib/features/tasks/presentation/notifiers/tasks_notifier.dart`
- Extend `update(int id, {String? title, String? description, TaskPriority? priority, DateTime? dueAt, int? projectId})` to forward `projectId` to `_repository.update(...)`.
- Optionally tighten `create` to `required int projectId`, matching the requirement that no task is created without a project. Check call sites with `rg 'notifier.create' lib` first.

## Step 5: Refresh and navigation polish

- After creating a task from a project's screen, `TasksNotifier.create` already calls `refresh()`, which re-queries with the current `_filters` (kept project-scoped), so the new task appears. Verify `refresh()` uses `_filters` (line ~56).
- Back from the task form returns to the project-scoped list via `context.pop()`.
- After creating a new project from the projects screen, the user should be able to tap it immediately: `ProjectsNotifier.create` calls refresh; confirm `ProjectsLoaded` includes the new project. (No code change if already true.)
- Decide whether the bottom nav / profile icon navigation still exposes the global `/tasks` list (`TasksScreen` with no project). Keep it, but note that creating from there now requires choosing a project.

## Step 6: Edge cases

- Archived projects: dropdown should include only active projects (`ProjectsLoaded.projects` when `_showArchived` is false); if editing a task whose project is archived, keep the current project id selectable or show its name via `_task.project?.name`.
- Deep link to `/projects/:id/tasks` without `extra`: AppBar falls back to `'Tasks'`; optionally resolve project name from `projectsNotifierProvider`.
- Task with `project == null` (legacy): visible only under global `/tasks`; editing forces choosing a project before save.
- `TaskFilters(projectId: 0)` means unassigned tasks on the API; never pass 0 from an actual project id.

## Step 7: Verification checklist

- [ ] Login/register/cold start with session lands on `/projects` (projects list).
- [ ] FAB on projects creates a project; list refreshes and shows it.
- [ ] Tapping a project opens `/projects/:id/tasks` with the project name in the AppBar.
- [ ] Tasks screen shows only tasks with that `project_id`; empty state when none.
- [ ] FAB opens the task form with the project preselected; submitting creates a task visible in that project's list.
- [ ] Creating a task without a project is impossible: the picker is required and validation blocks submit.
- [ ] Editing a task allows changing its project; moving it removes it from the old project list and adds it to the new one.
- [ ] `flutter analyze` passes; run existing tests if any (`rg --files test`).
- [ ] Confirm dialogs still work for project/task deletes (unchanged from 383108a).

## Files touched (for orientation)

1. `lib/core/router/routes.dart` — new route constants + helper.
2. `lib/core/router/app_router.dart` — projects-first redirect, project tasks route.
3. `lib/features/projects/presentation/screens/projects_screen.dart` — tile `onTap`.
4. `lib/features/tasks/presentation/screens/tasks_screen.dart` — project scope params, filter, title, FAB extra.
5. `lib/features/tasks/presentation/screens/task_form_screen.dart` — project picker, projectId param, pass to create/update.
6. `lib/features/tasks/presentation/notifiers/tasks_notifier.dart` — `update(..., projectId)`.
