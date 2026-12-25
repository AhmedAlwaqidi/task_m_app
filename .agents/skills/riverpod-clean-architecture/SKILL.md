---
name: riverpod-clean-architecture
description: How Riverpod 3.x wires the feature-first layers — one provider file per layer, which provider kind fits which object (Provider / AsyncNotifierProvider / family / autoDispose), refresh and invalidation policy, the AuthState pattern, overriding providers at the composition root and in tests, and the forbidden legacy providers. Use when writing or reviewing any provider, Notifier, or DI wiring.
---

# Riverpod Clean Architecture Wiring

Riverpod is the **only** state and DI framework here. No `get_it`, no `package:provider`, and none of the legacy providers (`StateProvider`, `StateNotifierProvider`, `ChangeNotifierProvider`, `FutureProvider` for mutable state, `Provider` for anything async-and-mutable).

## Provider kinds, by role

| Object | Provider kind | Example |
|---|---|---|
| Config / immutable singleton | `Provider` | `clockProvider`, `envProvider` |
| `Dio`, interceptors | `Provider` | `dioProvider` |
| Data source, repository impl | `Provider` | `authRepositoryProvider` |
| Session-lifetime state (auth) | `NotifierProvider` (no autoDispose) | `authNotifierProvider` |
| Screen state (lists, forms) | `AsyncNotifierProvider.autoDispose` | `taskListProvider` |
| Parameterised lookups (`taskById`) | `AsyncNotifierProvider.autoDispose.family` | `taskByIdProvider` |
| Derived pure value from a watched provider | `Provider` with `ref.watch` | `canSubmitProvider` |

## Rules

1. **One provider file per layer.** `core/network/dio_provider.dart`, `features/<f>/data/<f>_providers.dart`, `features/<f>/presentation/providers/<f>_providers.dart`. A provider lives next to the class it constructs.
2. **State is an immutable class** with `copyWith` and value equality; a `Notifier` assigns a new state, never mutates in place. Sealed state hierarchies (`sealed class AuthState`) over nullable-field grab bags.
3. **AsyncNotifier state** is `AsyncValue<T>` only through `build()`; mutation methods either patch `state` with a new value or `ref.invalidate(...)` — never a second copy of the data inside the notifier.
4. **Widgets read with `ref.watch`, act with `ref.read`.** Never `watch` inside a callback; never build a provider inside `build()` beyond a one-line `ref.watch(xProvider).select(...)`.
5. **Refresh policy:** after a mutation, patch local state when the server returned the full resource; otherwise `ref.invalidate(<listProvider>)`. One invalidation per mutation, not a burst.
6. **`family` args are stable, hashable values** (`int` id, small `enum`); never a mutable object or a `Map`.
7. **Cross-feature reads** go through the owning feature's presentation provider or a `domain` repository provider — never its internal notifier.
8. **Composition root:** `ProviderScope` in `app.dart` with `overrides: [clockProvider.overrideWithValue(SystemClock()), secureStorageProvider.overrideWithValue(...)]` only where the platform seam must change (tests, debug). Production code constructs its own concretes.

## Canonical shapes

```dart
// data layer provider (features/tasks/data/tasks_providers.dart)
final taskRemoteDataSourceProvider = Provider<TaskRemoteDataSource>(
  (ref) => TaskRemoteDataSourceImpl(ref.watch(dioProvider)),
);
final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepositoryImpl(ref.watch(taskRemoteDataSourceProvider)),
);

// ViewModel (features/tasks/presentation/notifiers/task_list_notifier.dart)
final taskListProvider =
    AsyncNotifierProvider.autoDispose<TaskListNotifier, TaskListState>(
  TaskListNotifier.new,
);

class TaskListNotifier extends AutoDisposeAsyncNotifier<TaskListState> {
  @override
  Future<TaskListState> build() async => TaskListState.initial(
        await ref.watch(taskRepositoryProvider).list(const TaskFilters()),
      );

  Future<void> toggleStatus(Task task) async {
    final repo = ref.read(taskRepositoryProvider);
    final result = await repo.updateStatus(task.id, task.status.next);
    switch (result) {
      case Ok(:final value):
        state = AsyncData(ref.read(stateProvider).withTask(value));
      case Err(:final failure):
        // surface through state; the screen renders it
        state = AsyncData(ref.read(stateProvider).withError(failure));
    }
  }
}
```

```dart
// Auth state — session lifetime, sealed, single write path
sealed class AuthState {}
final class AuthUnknown extends AuthState {}
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);
  final User user;
}
final class AuthUnauthenticated extends AuthState {}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
```

## Test overrides

```dart
final container = ProviderContainer(overrides: [
  taskRepositoryProvider.overrideWithValue(FakeTaskRepository()),
  clockProvider.overrideWithValue(FakeClock(fixed: DateTime.utc(2026, 1, 1))),
]);
addTearDown(container.dispose);
```

Never mock or fake a Notifier; fake the repository/data source behind it.

## Anti-patterns

- `ChangeNotifier` + `Consumer` next to a `Notifier` — two state systems.
- A `Provider<MyService>` whose `create` does async work and stores a mutable service.
- Notifier holding `List<Task> _items` privately and exposing it — state belongs in the immutable state object.
- `ref.refresh` in `build()`, or watching a provider inside its own family body.
- Overriding production providers in `main.dart` instead of the composition root.

## Related skills

`flutter-clean-architecture` (where providers live), `typed-results-and-failures` (what Notifiers handle), `testing-strategy` (container tests), `flutter-conventions-index` (house rules).
