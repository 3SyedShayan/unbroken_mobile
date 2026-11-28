---
inject: true
before: part
to: "lib/features/core/<%= h.changeCase.snake(feature || name) %>/views/<%= h.changeCase.snake(name) %>/<%= h.changeCase.snake(name) %>.dart"
skip_if: unbroken_mobile/services/fault/faults.dart
---
import 'package:unbroken_mobile/services/fault/faults.dart';