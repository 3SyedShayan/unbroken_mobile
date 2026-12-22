part of 'cubit.dart';

class ActiveTaskState extends Equatable {
  final ActiveTaskSession? session;
  final DateTime? tickNow;
  final bool shouldShowAlarmScreen;
  final ({String taskId, String dayKey})? pendingExternalCompletion;
  final BlocState<ActiveTaskSession?> action;

  const ActiveTaskState({
    this.session,
    this.tickNow,
    this.shouldShowAlarmScreen = false,
    this.pendingExternalCompletion,
    required this.action,
  });

  ActiveTaskState.def()
    : session = null,
      tickNow = null,
      shouldShowAlarmScreen = false,
      pendingExternalCompletion = null,
      action = BlocState<ActiveTaskSession?>();

  bool get hasActiveTask => session != null;

  bool isTaskActive(String taskId) => session?.taskId == taskId;

  DateTime get effectiveNow => tickNow ?? DateTime.now();

  ActiveTaskState copyWith({
    ActiveTaskSession? session,
    bool clearSession = false,
    DateTime? tickNow,
    bool clearTickNow = false,
    bool? shouldShowAlarmScreen,
    ({String taskId, String dayKey})? pendingExternalCompletion,
    bool clearPendingExternalCompletion = false,
    BlocState<ActiveTaskSession?>? action,
  }) {
    return ActiveTaskState(
      session: clearSession ? null : (session ?? this.session),
      tickNow: clearTickNow ? null : (tickNow ?? this.tickNow),
      shouldShowAlarmScreen:
          shouldShowAlarmScreen ?? this.shouldShowAlarmScreen,
      pendingExternalCompletion: clearPendingExternalCompletion
          ? null
          : (pendingExternalCompletion ?? this.pendingExternalCompletion),
      action: action ?? this.action,
    );
  }

  @override
  List<Object?> get props => [
    session,
    tickNow,
    shouldShowAlarmScreen,
    pendingExternalCompletion,
    action,
  ];
}
