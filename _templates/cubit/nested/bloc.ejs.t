---
to: "lib/features/core/<%= h.changeCase.snake(name) %>/viewmodel/cubit.dart"
---
<% pascal = h.changeCase.pascal(name) %>
<% cubit = pascal+"Cubit" %>
import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/<%= h.changeCase.snake(name) %>/repositories/<%= h.changeCase.snake(name) %>_repo.dart';
import 'package:unbroken_mobile/services/fault/faults.dart';

part 'state.dart';

class <%= cubit %> extends Cubit<<%= pascal %>State> {
  static <%= cubit %> c(BuildContext context, [bool listen = false]) =>
      BlocProvider.of<<%= cubit %>>(context, listen: listen);

  final <%= pascal %>Repo _repo;

  <%= cubit %>({<%= pascal %>Repo? repo})
      : _repo = repo ?? <%= pascal %>Repo.ins,
        super(<%= pascal %>State.def());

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

  void reset() => emit(<%= pascal %>State.def());
}
