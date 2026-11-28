---
inject: true
after: _<%= h.changeCase.pascal(name) %>Parser
to: "lib/features/core/<%= h.changeCase.snake(name) %>/repositories/<%= h.changeCase.snake(name) %>_parser.dart"
---
<% args.forEach(function(arg){ %>
  static Map<String, dynamic> <%= h.changeCase.camel(arg.module) %>(Map<String, dynamic> data) => data;
<% }); %>
