---
name: flutter-clean-architecture
description: Feature-first clean architecture for this Flutter app — the exact layer shape (`lib/features/<feature>/{domain,data,presentation}` plus `lib/core`, `lib/shared`), what each layer may and may not import, where repository interfaces vs implementations and DTO mappers live, cross-feature rules, and the folder template every new feature copies. Use when deciding which layer or file code belongs in, scaffolding a new feature, or reviewing layer-boundary violations.
---

# Flutter Clean Architecture

This skill fixes the architecture **shape** for this repo. House rules live in `flutter-conventions-index`; this skill names the folders and the allowed imports.

## The three layers

Every feature folder has exactly three subfolders:

| Layer | Contents | May import |
|---|---|---|
| `presentation/` | Screens, widgets, Notifiers (ViewModels), provider files | `domain`, `core`, `shared`, `flutter/material`, `flutter_riverpod` |
| `domain/` | Entities, value objects, repository **interfaces**, failures, pure functions | `core` (errors, clock) only. **Never** `data`, `presentation`, `dio`, `flutter/material`, `flutter_riverpod` |
| `data/` | DTOs + mappers, remote data sources, repository **implementations** | `domain`, `core` |

`core/` is shared plumbing (config, network, storage, router, theme, shared widgets, utils). `shared/` holds value types two or more features consume (pagination meta, result helpers). A feature never imports another feature's `data` or `presentation`; if a second feature needs it, the need belongs in a repository interface in the owning feature's `domain` or in `shared`.

## File placement rules

1. A repository **interface** is `features/<f>/domain/repositories/<name>_repository.dart` (`abstract interface class`). Its implementation is `features/<f>/data/repositories/<name>_repository_impl.dart`.
2. DTOs are `features/<f>/data/models/<name>_dto.dart` with hand-written `fromJson`/`toJson`; a `toDomain()` mapper converts DTO → entity. Entities never know about JSON.
3. HTTP calls live only in `features/<f>/data/datasources/<name>_remote_data_source.dart`. No `Dio` outside `core/network` and data sources.
4. ViewModels are `features/<f>/presentation/notifiers/<name>_notifier.dart`; their providers in `features/<f>/presentation/providers/<name>_providers.dart`.
5. Domain failures are `features/<f>/domain/failures/<name>_failure.dart` extending the sealed `Failure` from `core/error/failure.dart`.

## Rules

- Dependency graph points **downward only**: presentation → domain ← data; core below all.
- Repositories return `Result<T, F extends Failure>` (see `typed-results-and-failures`); they never throw and never leak `DioException`.
- ViewModels call repository interfaces only; screens call ViewModels only; widgets contain no logic.
- IDs are typed (`typedef TaskId = int`) or plain `int` with a named getter; no untyped primitives crossing layers.
- No `part`/`part of` files, no barrels that hide a layer.
- One primary declaration per file; the file is named after it (`task_list_notifier.dart` holds `TaskListNotifier`).

## Feature template

```
features/<feature>/
├── domain/
│   ├── entities/
│   ├── value_objects/
│   ├── repositories/          # interfaces only
│   └── failures/
├── data/
│   ├── models/                # DTOs + toDomain()
│   ├── datasources/
│   └── repositories/          # <Name>RepositoryImpl
└── presentation/
    ├── providers/
    ├── notifiers/
    ├── screens/
    └── widgets/
```

## Anti-patterns

- An entity with `fromJson`, or a DTO leaking into a ViewModel.
- A repository interface implemented by the ViewModel, or a ViewModel constructing a data source directly.
- Feature A importing `features/B/data/...` or `features/B/presentation/...`.
- `flutter/material` or `flutter_riverpod` imported in `domain/`.
- A `core/` folder that grows feature-specific code — anything with a single feature's name belongs in that feature.

## Related skills

`flutter-conventions-index` (house rules), `riverpod-clean-architecture` (wiring the layers), `typed-results-and-failures` (error spine), `api-client-dio` (network layer).
