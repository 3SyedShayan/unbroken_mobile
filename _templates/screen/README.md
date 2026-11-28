# Screen Templates — Feature-First Architecture

Generates screen boilerplate under `lib/features/core/<feature>/views/<screen>/`:

- `hygen screen new <screen> --feature <feature> --formData <true|false> --formKeys "a,b" --widgets "header,card"`
- `hygen screen _widget <screen> --feature <feature> --widgets "header,footer"`
- `hygen screen consumer <screen> --feature <feature> --arg "cubit:module:state"`
- `hygen screen listener <screen> --feature <feature> --arg "cubit:module:state"`

Generated files use `lib/shared/widgets/core/screen/screen.dart`, `lib/shared/widgets/feedback/app_snackbars.dart`, `_state.dart`, `listeners/`, `static/`, and `widgets/` `part` files.
See `docs/tooling/HYGEN.md` and `docs/screens/STRUCTURE.md` for full details.
