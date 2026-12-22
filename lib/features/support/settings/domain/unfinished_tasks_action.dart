import 'package:json_annotation/json_annotation.dart';

/// How unfinished daily tasks are handled when a logical day ends or is ended early.
@JsonEnum(valueField: 'storageKey')
enum UnfinishedTasksAction {
  sendToTasks(
    storageKey: 'sendToTasks',
    label: 'To Tasks',
    description:
        'Move unfinished daily tasks to Tasks as Old Tasks at day end',
  ),
  rolloverToToday(
    storageKey: 'rolloverToToday',
    label: 'To Today',
    description: 'Carry yesterday\'s unfinished daily tasks forward to today',
  ),
  off(
    storageKey: 'off',
    label: 'Off',
    description: 'Leave unfinished daily tasks in past history',
  );

  final String storageKey;
  final String label;
  final String description;

  const UnfinishedTasksAction({
    required this.storageKey,
    required this.label,
    required this.description,
  });

  static UnfinishedTasksAction fromStorageKey(String? raw) {
    for (final value in UnfinishedTasksAction.values) {
      if (value.storageKey == raw) return value;
    }
    return UnfinishedTasksAction.sendToTasks;
  }
}
