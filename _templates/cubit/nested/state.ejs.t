---
to: "lib/features/core/<%= h.changeCase.snake(name) %>/viewmodel/state.dart"
---
<% pascal = h.changeCase.pascal(name) %>
<% rootClass = h.changeCase.pascal(name)+"State" %>
part of 'cubit.dart';
<%= props = "" %>
<%= constructor = "" %>
<%= defConstructor = "" %>
<%= equatable = "" %>
<%= copyWithArgs = "" %>
<%= copyWithBody = "" %>

<% args.forEach(function(arg, index){ %>
<% cModule = h.changeCase.camel(arg.module) %>
<% model = h.changeCase.pascal(arg.model) %>
<% isLast = index === args.length - 1 %>
<% props += "  final BlocState<"+model+"> "+cModule+";\n" %>
<% constructor += "    required this."+cModule+",\n" %>
<% defConstructor += "        "+cModule+" = BlocState()" + (isLast ? "" : ",") + "\n" %>
<% equatable += "        "+cModule+",\n" %>
<% copyWithArgs += "    BlocState<"+model+">? "+cModule+",\n" %>
<% copyWithBody += "      "+cModule+": "+cModule+" ?? this."+cModule+",\n" %>
<% }); %>

@immutable
class <%= rootClass %> extends Equatable {
  // --- nested states --- //
<%- props %>
  // --- state data --- //

  const <%= rootClass %>({
<%- constructor %>  });

  <%= rootClass %>.def()
      : // root-def-constructor
<%- defConstructor %>        ;

  <%= rootClass %> copyWith({
<%- copyWithArgs %>  }) {
    return <%= rootClass %>(
<%- copyWithBody %>    );
  }

  @override
  List<Object?> get props => [
        // root-state-props
<%- equatable %>
      ];
}
