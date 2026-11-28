---
inject: true
before: part
to: "lib/features/core/<%= h.changeCase.snake(feature || name) %>/views/<%= h.changeCase.snake(name) %>/<%= h.changeCase.snake(name) %>.dart"
skip_if: <%= h.changeCase.snake(arg.cubit) %>/viewmodel/cubit.dart
---
import 'package:unbroken_mobile/features/core/<%= h.changeCase.snake(arg.cubit) %>/viewmodel/cubit.dart';