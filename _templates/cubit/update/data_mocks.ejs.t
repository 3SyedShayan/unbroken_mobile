---
inject: true
after: _<%= h.changeCase.pascal(name) %>Mocks
to: "lib/features/core/<%= h.changeCase.snake(name) %>/repositories/<%= h.changeCase.snake(name) %>_mocks.dart"
---
<% args.forEach(function(arg){ %>
  static Future<Map<String, dynamic>> <%= h.changeCase.camel(arg.module) %>() {
    return Future.value({'message': 'mock', 'data': {}});
  }
<% }); %>
