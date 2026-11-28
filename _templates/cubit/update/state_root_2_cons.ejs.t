---
inject: true
after: const <%= h.changeCase.pascal(name) %>State
to: "lib/features/core/<%= h.changeCase.snake(name) %>/viewmodel/state.dart"
---
<%_ args.forEach(function(arg){ _%>
    required this.<%= h.changeCase.camel(arg.module); %>,
<%_ }); _%>
