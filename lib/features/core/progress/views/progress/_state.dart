part of 'progress.dart';

class _ScreenState extends ChangeNotifier {
  static _ScreenState s(BuildContext context, [bool listen = false]) =>
      Provider.of<_ScreenState>(context, listen: listen);

  ActivityFilter _filter = ActivityFilter.all;
  ActivityFilter get filter => _filter;

  DateTime? _selectedDay;
  DateTime? get selectedDay => _selectedDay;

  int? _scrubbedChartIndex;
  int? get scrubbedChartIndex => _scrubbedChartIndex;

  bool _disposed = false;

  _ScreenState(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !context.mounted) return;
      final range = ProgressRange.fromKey(
        SettingsCubit.c(context).state.settings.progressRange,
      );
      ensureWindows(context, range);
      final user = AuthCubit.c(context).state.user;
      final docId = user?.firestoreDocumentId ?? user?.uid;
      if (docId != null) {
        GoalsCubit.c(context).startObserving(docId);
        TasksCubit.maybeOf(context)?.startObserving(docId);
      }
    });
  }

  void ensureWindows(BuildContext context, ProgressRange range) {
    HabitsCubit.c(context).ensureHistoryWindowDays(range.requiredFetchDays);
    FocusCubit.c(context).ensureHistoryWindowDays(range.requiredFetchDays);
  }

  void setFilter(ActivityFilter next) {
    _filter = next;
    _scrubbedChartIndex = null;
    notifyListeners();
  }

  void onScrubChartIndex(int? index, List<ProgressChartPoint> points) {
    _scrubbedChartIndex = index;
    if (index != null && index >= 0 && index < points.length) {
      final point = points[index];
      if (!point.isWeeklyBucket) {
        _selectedDay = DateTime(
          point.startDay.year,
          point.startDay.month,
          point.startDay.day,
        );
      }
    } else if (index == null) {
      _selectedDay = null;
    }
    notifyListeners();
  }

  void onRangeChanged(BuildContext context, ProgressRange range) {
    _selectedDay = null;
    _scrubbedChartIndex = null;
    notifyListeners();
    SettingsCubit.c(context).setProgressRange(range.storageKey);
    ensureWindows(context, range);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
