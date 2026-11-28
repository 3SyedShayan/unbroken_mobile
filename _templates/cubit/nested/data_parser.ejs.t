---
to: "lib/features/core/<%= h.changeCase.snake(name) %>/repositories/<%= h.changeCase.snake(name) %>_parser.dart"
---
// ignore_for_file: unused_element
<% pascal = h.changeCase.pascal(name) %>
part of '<%= h.changeCase.snake(name) %>_repo.dart';

class _<%= pascal %>Parser {
<% args.forEach(function(arg){ %>
<% cModule = h.changeCase.camel(arg.module) %>
  static Map<String, dynamic> <%= cModule %>(Map<String, dynamic> data) => data;

<% }); %>
}
