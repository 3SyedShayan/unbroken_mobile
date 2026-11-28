---
inject: true
after: /// --- repo functions --- ///
to: "lib/features/core/<%= h.changeCase.snake(name) %>/repositories/<%= h.changeCase.snake(name) %>_repo.dart"
---
<% pascal = h.changeCase.pascal(name) %>
<% args.forEach(function(arg){ %>
<% cModule = h.changeCase.camel(arg.module) %>
  Future<Map<String, dynamic>> <%= cModule %>() =>
      _<%= pascal %>Provider.<%= cModule %>();

<% }); %>
