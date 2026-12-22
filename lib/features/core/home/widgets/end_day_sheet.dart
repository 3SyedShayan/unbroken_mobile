import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/home/domain/today_summary_calculator.dart';
import 'package:unbroken_mobile/features/support/settings/domain/unfinished_tasks_action.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

Future<void> showEndDaySheet(
  BuildContext context, {
  required DateTime naturalToday,
  required DateTime tomorrow,
  required TodaySummary todaySummary,
  required int unfinishedTasksCount,
  required UnfinishedTasksAction defaultAction,
  required int dayEndHour,
  required ValueChanged<UnfinishedTasksAction> onConfirm,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => EndDaySheet(
      naturalToday: naturalToday,
      tomorrow: tomorrow,
      todaySummary: todaySummary,
      unfinishedTasksCount: unfinishedTasksCount,
      defaultAction: defaultAction,
      dayEndHour: dayEndHour,
      onConfirm: onConfirm,
    ),
  );
}

class EndDaySheet extends StatefulWidget {
  final DateTime naturalToday;
  final DateTime tomorrow;
  final TodaySummary todaySummary;
  final int unfinishedTasksCount;
  final UnfinishedTasksAction defaultAction;
  final int dayEndHour;
  final ValueChanged<UnfinishedTasksAction> onConfirm;

  const EndDaySheet({
    super.key,
    required this.naturalToday,
    required this.tomorrow,
    required this.todaySummary,
    required this.unfinishedTasksCount,
    required this.defaultAction,
    required this.dayEndHour,
    required this.onConfirm,
  });

  @override
  State<EndDaySheet> createState() => _EndDaySheetState();
}

class _EndDaySheetState extends State<EndDaySheet> {
  late UnfinishedTasksAction _action;

  @override
  void initState() {
    super.initState();
    _action = widget.defaultAction;
  }

  String _formatDayEndHour(int hour) {
    final h = hour % 12;
    final display = h == 0 ? 12 : h;
    final suffix = hour < 12 ? 'AM' : 'PM';
    return '$display:00 $suffix';
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final todayName = DateFormat('EEEE').format(widget.naturalToday);
    final tomorrowName = DateFormat('EEEE').format(widget.tomorrow);
    final tomorrowFormatted = DateFormat('EEEE, MMM d').format(widget.tomorrow);
    final hourLabel = _formatDayEndHour(widget.dayEndHour);

    return AppModalBase(
      icon: Icon(Icons.nights_stay_rounded, color: AppTheme.c.accent),
      title: 'End $todayName early?',
      subtitle:
          'Lock in $todayName permanently and switch to $tomorrowFormatted to plan tomorrow\'s tasks.',
      actions: [
        AppButton(
          label: 'Start Planning $tomorrowName',
          style: .primary,
          size: .medium,
          mainAxisSize: .max,
          onTap: () {
            Navigator.pop(context);
            widget.onConfirm(_action);
          },
        ),
        AppButton(
          label: 'Cancel',
          style: .creamy,
          size: .small,
          mainAxisSize: .max,
          onTap: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _DayWrapUpCard(
            todayName: todayName,
            tomorrowName: tomorrowName,
            hourLabel: hourLabel,
            summary: widget.todaySummary,
          ),
          if (widget.unfinishedTasksCount > 0) ...[
            Space.y.t12,
            _UnfinishedTasksActionCard(
              unfinishedCount: widget.unfinishedTasksCount,
              tomorrowName: tomorrowName,
              action: _action,
              onChanged: (val) => setState(() => _action = val),
            ),
          ],
        ],
      ),
    );
  }
}

class _DayWrapUpCard extends StatelessWidget {
  final String todayName;
  final String tomorrowName;
  final String hourLabel;
  final TodaySummary summary;

  const _DayWrapUpCard({
    required this.todayName,
    required this.tomorrowName,
    required this.hourLabel,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.a.t12,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summary.habitsTotal > 0 || summary.tasksTotal > 0) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (summary.habitsTotal > 0)
                  _SummaryChip(
                    label:
                        '🔥 ${summary.habitsCompleted}/${summary.habitsTotal} habits',
                    isDone: summary.habitsCompleted >= summary.habitsTotal,
                  ),
                if (summary.tasksTotal > 0)
                  _SummaryChip(
                    label:
                        '✓ ${summary.tasksCompleted}/${summary.tasksTotal} tasks',
                    isDone: summary.tasksCompleted >= summary.tasksTotal,
                  ),
              ],
            ),
            Space.y.t08,
          ],
          Text(
            summary.isUnbroken
                ? '✨ $todayName is unbroken! Ending the day permanently locks in today\'s progress and switches to $tomorrowName.'
                : 'Ending $todayName is permanent — today\'s progress will be locked in and you won\'t be able to go back before $hourLabel.',
            style: AppText.b2.cl(
              summary.isUnbroken ? AppTheme.c.success : AppTheme.c.subText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final bool isDone;

  const _SummaryChip({required this.label, required this.isDone});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.sym(8, 3),
      decoration: BoxDecoration(
        color: isDone
            ? AppTheme.c.success.withValues(alpha: 0.12)
            : AppTheme.c.subBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppText.l1b.cl(
          isDone ? AppTheme.c.success : AppTheme.c.subText,
        ),
      ),
    );
  }
}

class _UnfinishedTasksActionCard extends StatelessWidget {
  final int unfinishedCount;
  final String tomorrowName;
  final UnfinishedTasksAction action;
  final ValueChanged<UnfinishedTasksAction> onChanged;

  const _UnfinishedTasksActionCard({
    required this.unfinishedCount,
    required this.tomorrowName,
    required this.action,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final taskWord = unfinishedCount == 1 ? 'task' : 'tasks';
    final subtitle = switch (action) {
      UnfinishedTasksAction.sendToTasks =>
        'Move remaining $taskWord to Tasks as Old Tasks',
      UnfinishedTasksAction.rolloverToToday =>
        'Move remaining $taskWord to $tomorrowName\'s list (today\'s progress stays recorded)',
      UnfinishedTasksAction.off => 'Leave remaining $taskWord in today\'s history',
    };

    return Container(
      padding: Space.a.t12,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$unfinishedCount unfinished $taskWord',
            style: AppText.b1b.cl(AppTheme.c.text),
          ),
          Space.y.t04,
          Text(subtitle, style: AppText.b2.cl(AppTheme.c.subText)),
          Space.y.t12,
          Container(
            padding: Space.sym(3, 3),
            decoration: BoxDecoration(
              color: AppTheme.c.subBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.c.border, width: 1),
            ),
            child: Row(
              children: [
                for (final option in UnfinishedTasksAction.values)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => onChanged(option),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: AppProps.fast,
                        curve: Curves.easeOutCubic,
                        padding: Space.sym(8, 6),
                        decoration: BoxDecoration(
                          color: action == option
                              ? AppTheme.c.specBackground
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          switch (option) {
                            UnfinishedTasksAction.sendToTasks => 'To Tasks',
                            UnfinishedTasksAction.rolloverToToday =>
                              'To Tomorrow',
                            UnfinishedTasksAction.off => 'Leave',
                          },
                          textAlign: TextAlign.center,
                          style: AppText.l1b.cl(
                            action == option
                                ? AppTheme.c.accent
                                : AppTheme.c.subText,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
