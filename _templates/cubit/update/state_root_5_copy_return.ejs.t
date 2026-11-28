---
inject: true
after: return <%= h.changeCase.pascal(name) %>State
to: "lib/features/core/<%= h.changeCase.snake(name) %>/viewmodel/state.dart"
---
<%_ args.forEach(function(arg){ _%>
<% cModule = h.changeCase.camel(arg.module) %>
      <%= cModule %>: <%= cModule %> ?? this.<%= cModule %>,
<%_ }); _%>
