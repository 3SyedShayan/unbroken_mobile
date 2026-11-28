---
to: "lib/features/core/<%= h.changeCase.snake(name) %>/repositories/<%= h.changeCase.snake(name) %>_data_provider.dart"
---
<% pascal = h.changeCase.pascal(name) %>
part of '<%= h.changeCase.snake(name) %>_repo.dart';

class _<%= pascal %>Provider {
<% args.forEach(function(arg){ %>
<% cModule = h.changeCase.camel(arg.module) %>
  static Future<Map<String, dynamic>> <%= cModule %>() async {
    try {
      final raw = <String, dynamic>{};
      return _<%= pascal %>Parser.<%= cModule %>(raw);
    } catch (e, st) {
      if (e is http.ClientException) {
        throw HttpFault.fromClientException(e, st);
      }
      if (e is Fault) rethrow;
      throw UnknownFault('Something went wrong!', st);
    }
  }
<% }); %>
}
