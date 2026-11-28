---
inject: true
to: lib/app.dart
after: "// bloc-imports-start"
before: "// bloc-imports-end"
skip_if: "features/core/<%= h.changeCase.snake(name) %>/viewmodel/cubit.dart"
---
import 'package:unbroken_mobile/features/core/<%= h.changeCase.snake(name) %>/viewmodel/cubit.dart';
