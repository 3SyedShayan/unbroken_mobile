# Cubit Nested Template — Feature-First Architecture

Generates a feature viewmodel & repository under `lib/features/core/<name>/`:

- `viewmodel/cubit.dart` (`<Name>Cubit` with `<Name>State.def()`)
- `viewmodel/state.dart` (`<Name>State` with `BlocState<T>` fields)
- `repositories/<name>_repo.dart` (with `@visibleForTesting` `.test()` / `ins=` seam & ADR-013 Map boundary)
- `repositories/<name>_data_provider.dart`, `<name>_parser.dart`, `<name>_mocks.dart`
- Injects import + `BlocProvider` into `lib/app.dart` between `// bloc-imports-start`/`end` and `// bloc-initiate-start`/`end`.

Usage:
```bash
hygen cubit nested <name> --args "fetch:ItemModel,update:ItemModel"
```
