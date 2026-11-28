part of '../progress.dart';

class _ProgressEmptyBody extends StatelessWidget {
  final ProgressSnapshot snapshot;
  final ValueChanged<ProgressRange> onRangeChanged;

  const _ProgressEmptyBody({
    required this.snapshot,
    required this.onRangeChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ListView(
      padding: Space.h.t20,
      children: [
        Space.y.t16,
        _ProgressHeader(
          selectedRange: snapshot.range,
          startDay: snapshot.startDay,
          endDay: snapshot.endDay,
          deltaVsPreviousPercent: null,
          onRangeChanged: onRangeChanged,
        ),
        Space.y.t32,
        const AppEmptyState(
          icon: Icons.insights_rounded,
          title: 'Your Progress Starts Today',
          subtitle:
              'Check off a habit or complete a daily task to start building your activity heatmap.',
        ),
      ],
    );
  }
}
