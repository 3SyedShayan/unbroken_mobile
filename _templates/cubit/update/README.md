# Cubit Update Template — Feature-First Architecture

Injects new `BlocState<T>` modules and repository methods into an existing feature under `lib/features/core/<name>/`:

- `viewmodel/cubit.dart` (before `void reset`)
- `viewmodel/state.dart` (properties, constructor, `.def()`, `copyWith`, `props`)
- `repositories/<name>_repo.dart`, `_data_provider.dart`, `_parser.dart`, `_mocks.dart`

Usage:
```bash
hygen cubit update <existing_feature_name> --args "archive:ItemModel"
```
