---
inject: true
to: lib/app.dart
after: // bloc-initiate-start
before: // bloc-initiate-end
skip_if: "BlocProvider<<%= h.changeCase.pascal(name) %>Cubit>"
---
        BlocProvider<<%= h.changeCase.pascal(name) %>Cubit>(create: (_) => <%= h.changeCase.pascal(name) %>Cubit()),
