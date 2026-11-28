---
to: "lib/features/core/<%= h.changeCase.snake(feature || name) %>/views/<%= h.changeCase.snake(name) %>/listeners/_<%= h.changeCase.snake(arg.state) %>.dart"
---
part of '../<%= h.changeCase.snake(name) %>.dart';
<% cubit = h.changeCase.pascal(arg.cubit) %>
<% module = h.changeCase.camel(arg.module) %>

class _<%= h.changeCase.pascal(arg.state) %>Listener extends StatelessWidget {
  const _<%= h.changeCase.pascal(arg.state) %>Listener();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<<%= cubit %>Cubit, <%= cubit %>State>(
      listenWhen: (a, b) => a.<%= module %> != b.<%= module %>,
      listener: (context, state) {
        if (state.<%= module %>.isFailed) {
          AppSnackbars.error(state.<%= module %>.errorMessage);
        }
        if (state.<%= module %>.isSuccess) {
          AppSnackbars.success('Request completed successfully');
        }
      },
      builder: (context, state) {
        if (!state.<%= module %>.isLoading) {
          return const SizedBox.shrink();
        }
        return const Center(child: CircularProgressIndicator());
      },
    );
  }
}
