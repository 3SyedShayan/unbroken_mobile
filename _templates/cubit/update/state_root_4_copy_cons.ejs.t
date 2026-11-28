---
inject: true
after: <%= h.changeCase.pascal(name) %>State copyWith
to: "lib/features/core/<%= h.changeCase.snake(name) %>/viewmodel/state.dart"
---
<%_ args.forEach(function(arg){ _%>
    BlocState<<%= h.changeCase.pascal(arg.model) %>>? <%= h.changeCase.camel(arg.module) %>,
<%_ }); _%>
