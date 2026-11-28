---
inject: true
after: root-def-constructor
to: "lib/features/core/<%= h.changeCase.snake(name) %>/viewmodel/state.dart"
---
<%_ args.forEach(function(arg){ _%>
        <%= h.changeCase.camel(arg.module); %> = BlocState(),
<%_ }); _%>
