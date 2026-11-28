---
inject: true
to: lib/router/router.dart
skip_if: import 'package:unbroken_mobile/router/routes.dart';
before: final navigator
---
import 'package:unbroken_mobile/router/routes.dart';
