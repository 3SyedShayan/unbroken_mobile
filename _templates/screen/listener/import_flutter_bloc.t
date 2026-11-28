---
inject: true
before: part
to: "lib/features/core/<%= h.changeCase.snake(feature || name) %>/views/<%= h.changeCase.snake(name) %>/<%= h.changeCase.snake(name) %>.dart"
skip_if: package:flutter_bloc/flutter_bloc.dart
---
import 'package:flutter_bloc/flutter_bloc.dart';