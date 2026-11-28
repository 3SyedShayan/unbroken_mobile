---
inject: true
after: // --- nested states --- //
to: "lib/features/core/<%= h.changeCase.snake(name) %>/viewmodel/state.dart"
---
<%_ args.forEach(function(arg){ _%>
  final BlocState<<%- h.changeCase.pascal(arg.model) %>> <%- h.changeCase.camel(arg.module) %>;
<%_ }); _%>
