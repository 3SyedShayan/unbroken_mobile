part of '../tasks.dart';

class _TasksEmptyView extends StatelessWidget {
  final VoidCallback onAddTask;

  const _TasksEmptyView({required this.onAddTask});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Center(
      child: SingleChildScrollView(
        padding: Space.h.t24,
        child: AppEmptyState(
          icon: Icons.upcoming_rounded,
          title: 'Capture tasks for later',
          subtitle:
              'Store tasks and reminders for the next days or weeks here. When you\'re ready to do them, pick them right into Today\'s Tasks.',
          actionLabel: 'Add Upcoming Task',
          onAction: onAddTask,
        ),
      ),
    );
  }
}
