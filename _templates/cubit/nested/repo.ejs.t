---
to: "lib/features/core/<%= h.changeCase.snake(name) %>/repositories/<%= h.changeCase.snake(name) %>_repo.dart"
---
<% pascal = h.changeCase.pascal(name) %>
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:unbroken_mobile/services/fault/faults.dart';

part '<%= h.changeCase.snake(name) %>_mocks.dart';
part '<%= h.changeCase.snake(name) %>_parser.dart';
part '<%= h.changeCase.snake(name) %>_data_provider.dart';

class <%= pascal %>Repo {
  static <%= pascal %>Repo _instance = <%= pascal %>Repo._();
  <%= pascal %>Repo._();
  factory <%= pascal %>Repo() => _instance;

  @visibleForTesting
  <%= pascal %>Repo.test();

  static <%= pascal %>Repo get ins => _instance;

  @visibleForTesting
  static set ins(<%= pascal %>Repo repo) => _instance = repo;

  /// --- repo functions --- ///
<% args.forEach(function(arg){ %>
<% cModule = h.changeCase.camel(arg.module) %>
  Future<Map<String, dynamic>> <%= cModule %>() =>
      _<%= pascal %>Provider.<%= cModule %>();

<% }); %>
}
