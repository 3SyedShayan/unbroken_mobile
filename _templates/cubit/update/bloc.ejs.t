---
inject: true
before: void reset
to: "lib/features/core/<%= h.changeCase.snake(name) %>/viewmodel/cubit.dart"
---
<% pascal = h.changeCase.pascal(name) %>
<% args.forEach(function(arg){ %>
<% cModule = h.changeCase.camel(arg.module) %>
<% model = h.changeCase.pascal(arg.model) %>
  Future<void> <%= cModule %>() async {
    emit(
      state.copyWith(
        <%= cModule %>: state.<%= cModule %>.toLoading(),
      ),
    );
    try {
      final raw = await _repo.<%= cModule %>();
      final data = <%= model %>.fromJson(raw);
      emit(
        state.copyWith(
          <%= cModule %>: state.<%= cModule %>.toSuccess(data: data),
        ),
      );
    } on Fault catch (e) {
      emit(
        state.copyWith(
          <%= cModule %>: state.<%= cModule %>.toFailed(fault: e),
        ),
      );
    } catch (e, s) {
      emit(
        state.copyWith(
          <%= cModule %>: state.<%= cModule %>.toFailed(
            fault: Fault.fromObjectAndStackTrace(e, s),
          ),
        ),
      );
    }
  }
<% }); %>
