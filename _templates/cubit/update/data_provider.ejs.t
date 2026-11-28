---
inject: true
after: _<%= h.changeCase.pascal(name) %>Provider
to: "lib/features/core/<%= h.changeCase.snake(name) %>/repositories/<%= h.changeCase.snake(name) %>_data_provider.dart"
---
<% pascal = h.changeCase.pascal(name) %>
<% args.forEach(function(arg){ %>
  static Future<Map<String, dynamic>> <%= h.changeCase.camel(arg.module) %>() async {
    try {
      final raw = <String, dynamic>{};
      return _<%= pascal %>Parser.<%= h.changeCase.camel(arg.module) %>(raw);
    } catch (e, st) {
      if (e is http.ClientException) {
        throw HttpFault.fromClientException(e, st);
      }
      if (e is Fault) rethrow;
      throw UnknownFault('Something went wrong!', st);
    }
  }
<% }); %>
