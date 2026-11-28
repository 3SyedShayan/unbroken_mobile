---
to: "lib/features/core/<%= h.changeCase.snake(feature || name) %>/views/<%= h.changeCase.snake(name) %>/_state.dart"
---
part of '<%= h.changeCase.snake(name) %>.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  <% if (formData) { %>
  final formKey = GlobalKey<FormBuilderState>();
  <% } %>
}
