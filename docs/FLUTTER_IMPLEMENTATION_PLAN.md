# TaskFlow — Flutter Integration Implementation Plan

Date: 2026-12-25
Backend state: Laravel 13 API complete through roadmap Phase 4 (`/api/v1`, Sanctum bearer tokens).
Mobile repo: separate repository `taskflow-mobile` (Flutter, Android + iOS). Nothing in this plan changes the backend unless a contract gap is found (see section 9).

## 1. Goal

A Flutter app that talks to the existing `/api/v1` API for every MVP flow: register, login, logout, profile, tasks CRUD with filters/search/sort/pagination, projects CRUD with archive. Contract source of truth: `docs/API_SPEC.md`. Folder layout and state rules: `docs/ARCHITECTURE.md` section 4.

## 2. Backend Contract Summary (as implemented)

Base path: `<API_BASE_URL>/api/v1` (for example `http://10.0.2.2:8000/api/v1` on the Android emulator, `http://localhost:8000/api/v1` on iOS simulator).

| Method | Path | Auth | Body / query | Success |
|---|---|---|---|---|
| POST | `/auth/register` | no, throttle 10/min | `name`, `email`, `password`, `password_confirmation`, `device_name?` | `201` `{user, token, token_type}` |
| POST | `/auth/login` | no, throttle 10/min | `email`, `password`, `device_name?` | `200` `{user, token, token_type}` |
| POST | `/auth/logout` | yes | none | `200` `data: null` |
| GET | `/auth/me` | yes | none | `200` user |
| PATCH | `/auth/me` | yes | `name?`, `email?` | `200` user |
| GET | `/projects` | yes | `is_archived` (`true`/`false`/`1`/`0`, default `false`), `search`, `sort` (`name`, `-name`, `created_at`, `-created_at`), `page`, `per_page` (max 100) | `200` list + `meta` |
| POST | `/projects` | yes | `name` (required, max 100, unique per user), `color?` (`#RRGGBB`, default `#3B82F6`), `is_archived?` | `201` project |
| GET | `/projects/{id}` | yes | none | `200` project |
| PATCH | `/projects/{id}` | yes | same fields, all optional | `200` project |
| DELETE | `/projects/{id}` | yes | none | `200` null; tasks keep, `project_id` becomes `null` |
| GET | `/tasks` | yes | `status`, `priority`, `project_id` (`0` = no project), `search` (title+description, max 100), `due_from`, `due_to` (ISO 8601, `due_to >= due_from`), `sort` (`due_at`, `-due_at`, `created_at`, `-created_at`, `updated_at`, `-updated_at`, `priority`, `-priority`; default `due_at` asc nulls last), `page`, `per_page` (max 100) | `200` list + `meta` |
| POST | `/tasks` | yes | `title` (required, max 255), `description?` (max 5000), `status?` (`todo`/`in_progress`/`done`, default `todo`), `priority?` (`low`/`medium`/`high`, default `medium`), `due_at?` (must be in the future on create), `project_id?` (must be owned by the user) | `201` task |
| GET | `/tasks/{id}` | yes | none | `200` task |
| PATCH | `/tasks/{id}` | yes | same fields, all optional; `due_at` may be past; `completed_at` is server-managed and ignored if sent | `200` task |
| DELETE | `/tasks/{id}` | yes | none | `200` null |
| GET | `/up` | no | none | `200` plain (outside envelope) |

Envelope:

```json
// success single
{ "success": true, "message": "Task retrieved.", "data": { } }
// success list
{ "success": true, "message": "Tasks retrieved.", "data": [ ], "meta": { "current_page": 1, "per_page": 15, "total": 0, "last_page": 1 } }
// error
{ "success": false, "message": "...", "code": "VALIDATION_ERROR", "errors": { "title": ["..."] } }
```

Error codes to map in the client: `VALIDATION_ERROR` (422), `UNAUTHENTICATED` (401), `NOT_FOUND` (404, also returned for another user's resource), `TOO_MANY_REQUESTS` (429), `SERVER_ERROR` (500), `METHOD_NOT_ALLOWED` (405).

Resource shapes (exact keys):

```
User:    id, name, email, created_at
Project: id, name, color, is_archived (bool), tasks_count (int, list/show/create/update only), created_at, updated_at
Task:    id, title, description (nullable), status, priority, due_at (nullable ISO 8601 UTC), completed_at (nullable ISO 8601 UTC),
         project ({id, name, color} | null), created_at, updated_at
```

Timestamps are ISO 8601 UTC strings (`2026-12-25T14:30:00.000000Z` from `toISOString()`); parse with `DateTime.parse(...).toLocal()`.

## 3. Phase 0 — Project Setup (mobile repo)

1. `flutter create taskflow_mobile` (org `com.taskflow`, Android min SDK matching Android 8.0 / API 26, iOS 14).
2. Dependencies: `flutter_riverpod`, `dio`, `go_router`, `flutter_secure_storage`. Dev: `flutter_test`, `mocktail` (or `http_mock_adapter` for Dio).
3. Create the folder skeleton from `ARCHITECTURE.md` 4.1: `lib/core/{config,network,storage,router,theme,widgets}`, `lib/features/{auth,tasks,projects,profile}`, `lib/shared`.
4. `lib/core/config/env.dart`: `const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000/api/v1');` Run with `--dart-define=API_BASE_URL=...`.
5. Android cleartext: allow `http://10.0.2.2` in debug `network_security_config.xml` only; release uses HTTPS. iOS debug ATS exception for localhost only.
6. Router shell with placeholder screens; `GET /up` health call from the splash screen to prove connectivity.

Check: app builds on emulator, splash shows health OK, `flutter test` passes.

## 4. Phase 1 — Core Networking Layer

Files in `lib/core/network/`:

- `api_client.dart`: one `Dio` with `BaseOptions(baseUrl: apiBaseUrl, connectTimeout: 15s, receiveTimeout: 15s, headers: {Accept: application/json, Content-Type: application/json})`.
- `auth_interceptor.dart`: reads token from `SecureStorage` and sets `Authorization: Bearer <token>`. On response `401`, clears the token, sets auth state to `unauthenticated`, and lets the router redirect. Must not loop on `/auth/login` or `/auth/register` failures (login returns 422, not 401, so this is safe; still skip on auth paths).
- `error_interceptor.dart`: converts `DioException` into `ApiException(message, code, statusCode, errors)`:
  - response body follows the error envelope: take `message`, `code`, `errors`;
  - no response (timeout/offline): `code = 'NETWORK_ERROR'`, friendly message;
  - unexpected shape: `code = 'SERVER_ERROR'`.
- `api_exception.dart`: typed class with `Map<String, List<String>> errors` helper `firstError(field)`.
- `envelope.dart`: `ApiEnvelope<T>` with `data`, `meta` (`PaginationMeta`: `currentPage`, `perPage`, `total`, `lastPage`, `hasMore`), `message`, and a `fromJson(json, (d) => ...)` parser. Repositories use it for every call.
- `pagination.dart` in `lib/shared/`: `PaginatedResult<T>(items, meta)`.

Rules: repositories never throw raw `DioException`; screens only see `ApiException`. Unknown JSON fields are ignored by model `fromJson`. IDs parsed with `(json['id'] as num).toInt()`.

Check: unit tests for envelope parsing, error mapping (422 with `errors`, 401, 404, network failure), and the auth interceptor header injection.

## 5. Phase 2 — Auth Feature

- `data/auth_api.dart`: `register`, `login`, `logout`, `me`, `updateProfile`.
- `data/auth_repository.dart`: calls API, stores/clears token and cached user in `SecureStorage`.
- `models/user.dart`: `User.fromJson`.
- `models/auth_response.dart`: `AuthResponse(user, token)`.
- `providers/auth_provider.dart`: `Notifier<AuthState>` where `AuthState` is `unknown | authenticated(User) | unauthenticated`. `AuthNotifier.restore()` reads token at startup and calls `GET /auth/me` to validate it (a 401 clears the session; a network error keeps the token and shows a retry state).
- `presentation/login_screen.dart`, `register_screen.dart`: client-side validation matching the API (name max 100, email format, password min 8 + confirmation match). Map 422 `errors` map onto field errors. Send `device_name` from `Platform` + device model (fallback `mobile`). On success: save token, set authenticated, GoRouter redirects to `/home`.
- `profile_screen.dart`: shows user, edit name/email (`PATCH /auth/me`), logout button calling `POST /auth/logout` (ignore errors except 401: always clear local session afterwards).
- Router guard (`lib/core/router/app_router.dart`): `redirect` reads `AuthState`; unauthenticated to `/login`; authenticated on `/login` or `/register` to `/home`.

Check: register, kill and relaunch app (still logged in), logout (old token returns 401), wrong password shows 422 message, duplicate email shows field error.

## 6. Phase 3 — Tasks Feature

Models in `features/tasks/models/`:
- `task.dart`: `Task` + `TaskProjectRef(id, name, color)`; `Task.fromJson`; `status` and `priority` parsed into `TaskStatus` / `TaskPriority` enums with `fromApi(String)` and `apiValue`. Unknown enum values fall back to `todo` / `medium`.
- `task_filters.dart`: immutable filter object: `status?`, `priority?`, `projectId?` (int, `0` for none), `search?`, `dueFrom?`, `dueTo?`, `sort` (default `'due_at'`), `perPage` (15). `toQueryParameters()` omits nulls and formats dates as `toUtc().toIso8601String()`.
- `paginated.dart`: reuse shared `PaginatedResult<Task>`.

API and state:
- `data/task_api.dart`: `list(filters, page)`, `get(id)`, `create(body)`, `update(id, body)`, `delete(id)`.
- `providers/task_list_provider.dart`: `AsyncNotifier<TaskListState>` with `filters`, `items`, `meta`, `isLoadingMore`. `loadFirstPage()`, `loadMore()` (guard on `meta.hasMore`), `refresh()`. Methods `createTask`, `updateTask`, `deleteTask`, `toggleStatus` that call the API and patch the list state or refresh it.
- `providers/task_form_provider.dart`: form state, submits `POST /tasks` or `PATCH /tasks/{id}`, applies 422 `errors` per field.

Screens:
- `task_list_screen.dart`: filter chips row (status, priority, project, sort), debounced search field (300 ms), pull-to-refresh, infinite scroll, four states (loading skeleton, empty with CTA, error with retry, data), swipe or menu delete with confirmation, checkbox to toggle `done` (send `PATCH` with `status`).
- `task_form_screen.dart` (create and edit): title, description, status, priority, due date/time picker (send `due_at` in UTC; on create enforce future date to match the API rule), project dropdown loaded from `GET /projects`.
- `task_detail_screen.dart`: all fields, `completed_at` shown when present, edit and delete actions.

Check: add, edit, complete, uncomplete, delete tasks; list reflects database; filters and search return expected results; scrolling loads page 2; 401 mid-session returns to login.

## 7. Phase 4 — Projects Feature

- `models/project.dart`: `Project` with `tasksCount` (`tasks_count`), `isArchived` (`is_archived`), `color` hex string. Helper to parse `#RRGGBB` into a Flutter `Color`.
- `data/project_api.dart`, `project_repository.dart`: list with `is_archived`, `search`, `sort`, pagination; create, update, delete.
- `providers/project_list_provider.dart`: `AsyncNotifier` with `showArchived` toggle (calls `is_archived=true/false`), pagination, CRUD methods.
- Screens: `project_list_screen.dart` (active/archived tabs, `tasks_count` badge, color dot, create FAB), `project_form_screen.dart` (name, color picker limited to `#RRGGBB`, archive switch in edit mode), project detail or filtered task list reached from a project row (sets `task_filters.projectId`).
- Task form project dropdown includes "No project" (`project_id: null`) and active projects; after a project is deleted, tasks render with `project: null` without extra work.

Check: create/edit/archive/delete project; deleting a project leaves tasks with no project; archived projects hidden from default list; project filter on task list works.

## 8. Phase 5 — Polish and Verification

1. Shared widgets in `core/widgets`: `AppButton`, `AppTextField`, `EmptyState`, `ErrorView` with retry, loading skeletons.
2. Error handling pass: every screen handles `NETWORK_ERROR`, `401` (global redirect), `404` (resource disappeared: refresh or pop), `429` (show message), `500`.
3. Tests: unit tests for models (`fromJson` with real payloads from `docs/API_SPEC.md`), filters (`toQueryParameters`), envelope; repository tests with a mocked Dio adapter for auth, tasks, projects; widget tests for login validation, task form validation, task list four states.
4. Manual test matrix: Android emulator against `php artisan serve` (`http://10.0.2.2:8000/api/v1`); optional iOS simulator; then a staging URL over HTTPS.
5. Backend smoke before release: `php artisan migrate --seed`, `php artisan test` (35 tests, 231 assertions), `GET /up` returns 200.

Check: full flow on device: register, project, task, filter, complete, logout, re-login.

## 9. Contract Gaps and Open Questions to Confirm First

1. **Timestamps format**: `API_SPEC.md` shows `2026-12-25T14:30:00Z` but the backend uses `toISOString()` (`2026-12-25T14:30:00.000000Z`). Dart `DateTime.parse` handles both; the test fixtures must use the real format. No backend change needed.
2. **Codegen decision (open in `ARCHITECTURE.md` section 8)**: plan assumes plain classes with hand-written `fromJson` / `toJson` (zero codegen dependency). Switch to `freezed` + `json_serializable` only if approved.
3. **`token_type`** is always `Bearer`; the client hardcodes the prefix and ignores the field.
4. **Rate limit 429 on auth** is per IP; show the server `message` and disable the submit button briefly.
5. **`GET /projects` default hides archived**; the archived view must send `is_archived=true` explicitly.
6. **`project_id: 0`** on `GET /tasks` means "no project"; do not confuse with null (omitted = any project).
7. **Login failure is 422**, not 401; only a bad/expired token on authenticated routes yields 401. The global 401 handler must not fire on login/register.

## 10. Definition of Done

- Every endpoint in section 2 is exercised by the app.
- `flutter test` passes; `flutter analyze` is clean.
- Manual flow from Phase 5 passes on at least one Android emulator.
- No token in logs or `SharedPreferences`; token only in `flutter_secure_storage`.
- No backend files changed unless an item in section 9 is confirmed as a backend issue.
