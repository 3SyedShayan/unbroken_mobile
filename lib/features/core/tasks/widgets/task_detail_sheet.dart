import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:intl/intl.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/features/core/focus/widgets/task_estimate_sheet.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/day_schedule_planner.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/task_category.dart';
import 'package:unbroken_mobile/features/core/tasks/domain/upcoming_task_grouper.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/services/notifications/local_notification_service.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

typedef TaskDetailSaveCallback = void Function({
  required String title,
  String? notes,
  String? scheduledDateKey,
  DateTime? reminderAt,
  int? estimatedMinutes,
  String? category,
  required bool clearNotes,
  required bool clearScheduledDate,
  required bool clearReminder,
  required bool clearEstimatedMinutes,
  required bool clearCategory,
});

Future<void> showTaskDetailSheet(
  BuildContext context, {
  UpcomingTask? task,
  required DateTime today,
  required bool weekStartsMonday,
  List<String> availableCategories = const [],
  bool isInToday = false,
  bool isPlanningTomorrow = false,
  bool isDoing = false,
  required TaskDetailSaveCallback onSave,
  VoidCallback? onStartDoing,
  VoidCallback? onScheduleTap,
  VoidCallback? onPushToToday,
  VoidCallback? onMoveToLater,
  VoidCallback? onDelete,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => TaskDetailSheet(
      task: task,
      today: today,
      weekStartsMonday: weekStartsMonday,
      availableCategories: availableCategories,
      isInToday: isInToday,
      isPlanningTomorrow: isPlanningTomorrow,
      isDoing: isDoing,
      onSave: onSave,
      onStartDoing: onStartDoing,
      onScheduleTap: onScheduleTap,
      onPushToToday: onPushToToday,
      onMoveToLater: onMoveToLater,
      onDelete: onDelete,
    ),
  );
}

/// Unified task create/edit sheet used by both Today and Tasks screens.
class TaskDetailSheet extends StatefulWidget {
  final UpcomingTask? task;
  final DateTime today;
  final bool weekStartsMonday;
  final List<String> availableCategories;
  final bool isInToday;
  final bool isPlanningTomorrow;
  final bool isDoing;
  final TaskDetailSaveCallback onSave;
  final VoidCallback? onStartDoing;
  final VoidCallback? onScheduleTap;
  final VoidCallback? onPushToToday;
  final VoidCallback? onMoveToLater;
  final VoidCallback? onDelete;

  const TaskDetailSheet({
    super.key,
    this.task,
    required this.today,
    required this.weekStartsMonday,
    this.availableCategories = const [],
    this.isInToday = false,
    this.isPlanningTomorrow = false,
    this.isDoing = false,
    required this.onSave,
    this.onStartDoing,
    this.onScheduleTap,
    this.onPushToToday,
    this.onMoveToLater,
    this.onDelete,
  });

  @override
  State<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends State<TaskDetailSheet> {
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  final TextEditingController _newCategoryController = TextEditingController();
  DateTime? _scheduledDate;
  TimeOfDay? _reminderTime;
  int? _estimatedMinutes;
  String? _category;
  bool _isAddingCategory = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _notesController = TextEditingController(text: widget.task?.notes ?? '');
    _estimatedMinutes = TaskEstimate.sanitize(widget.task?.estimatedMinutes);
    _category = TaskCategory.sanitize(widget.task?.category);
    final key = widget.task?.scheduledDateKey;
    _scheduledDate = key == null ? null : DaySettings.startOfDay(key);
    final rem = widget.task?.reminderAt;
    if (rem != null) {
      _reminderTime = TimeOfDay(hour: rem.hour, minute: rem.minute);
      _scheduledDate ??= DateTime(rem.year, rem.month, rem.day);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _newCategoryController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate ?? widget.today,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _scheduledDate = picked);
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null && mounted) {
      unawaited(LocalNotificationService.ins.requestPermissions());
      unawaited(
        LocalNotificationService.ins.requestExactAlarmPermissionIfNeeded(),
      );
      setState(() {
        _reminderTime = picked;
        if (_scheduledDate == null) {
          final now = DateTime.now();
          final todayCandidate = DateTime(
            widget.today.year,
            widget.today.month,
            widget.today.day,
            picked.hour,
            picked.minute,
          );
          _scheduledDate = todayCandidate.isAfter(now)
              ? widget.today
              : DateTime(
                  widget.today.year,
                  widget.today.month,
                  widget.today.day + 1,
                );
        }
      });
    }
  }

  void _commitNewCategory() {
    final clean = TaskCategory.sanitize(_newCategoryController.text);
    if (clean == null) return;
    final key = TaskCategory.normalizeKey(clean);
    final existing = widget.availableCategories.cast<String?>().firstWhere(
          (c) => c != null && TaskCategory.normalizeKey(c) == key,
          orElse: () => null,
        );
    setState(() {
      _category = existing ?? clean;
      _newCategoryController.clear();
      _isAddingCategory = false;
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final notes = _notesController.text.trim();
    if (_category == null && _isAddingCategory) {
      final pendingCategory = TaskCategory.sanitize(_newCategoryController.text);
      if (pendingCategory != null) {
        _category = pendingCategory;
      }
    }

    DateTime? reminderAt;
    if (_scheduledDate != null && _reminderTime != null) {
      reminderAt = DateTime(
        _scheduledDate!.year,
        _scheduledDate!.month,
        _scheduledDate!.day,
        _reminderTime!.hour,
        _reminderTime!.minute,
      );
    }

    widget.onSave(
      title: title,
      notes: notes.isEmpty ? null : notes,
      scheduledDateKey:
          _scheduledDate == null ? null : DaySettings.dayKey(_scheduledDate!),
      reminderAt: reminderAt,
      estimatedMinutes: _estimatedMinutes,
      category: _category,
      clearNotes: notes.isEmpty,
      clearScheduledDate: _scheduledDate == null,
      clearReminder: reminderAt == null,
      clearEstimatedMinutes: _estimatedMinutes == null,
      clearCategory: _category == null,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final canSave = _titleController.text.trim().isNotEmpty;
    final presets = UpcomingTaskGrouper.quickPresets(
      widget.today,
      weekStartsMonday: widget.weekStartsMonday,
    );
    final selectedKey =
        _scheduledDate == null ? null : DaySettings.dayKey(_scheduledDate!);
    final isIncompleteEdit = _isEditing && !widget.task!.isCompleted;
    final scheduledStart = DaySchedulePlanner.sanitizeStartMinutes(
      widget.task?.scheduledStartMinutes,
    );
    final showStartAction =
        isIncompleteEdit && !widget.isDoing && widget.onStartDoing != null;
    final showScheduleAction =
        isIncompleteEdit && widget.onScheduleTap != null;
    final showPushAction =
        isIncompleteEdit && !widget.isInToday && widget.onPushToToday != null;
    final showLaterAction =
        isIncompleteEdit && widget.isInToday && widget.onMoveToLater != null;
    final hasQuickActions = showStartAction ||
        showScheduleAction ||
        showPushAction ||
        showLaterAction;

    return AppModalBase(
      title: _isEditing ? 'Edit Task' : 'New Task',
      scrollable: true,
      actions: [
        AppButton(
          label: _isEditing ? 'Save Changes' : 'Add Task',
          style: .primary,
          size: .medium,
          mainAxisSize: .max,
          state: canSave ? .def : .disabled,
          onTap: _save,
        ),
        if (_isEditing && widget.onDelete != null)
          AppButton(
            label: 'Delete Task',
            style: .error,
            size: .small,
            mainAxisSize: .max,
            onTap: () {
              Navigator.pop(context);
              widget.onDelete!();
            },
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: Space.sym(14, 12),
            decoration: BoxDecoration(
              color: AppTheme.c.specBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.c.border, width: 1.2),
            ),
            child: TextField(
              controller: _titleController,
              maxLength: 300,
              autofocus: !_isEditing,
              style: AppText.b1b.cl(AppTheme.c.text),
              decoration: InputDecoration(
                hintText: 'What do you need to get done?',
                hintStyle: AppText.b1.cl(AppTheme.c.subText),
                border: InputBorder.none,
                isDense: true,
                counterText: '',
                contentPadding: Space.z,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (hasQuickActions) ...[
            Space.y.t12,
            Wrap(
              spacing: SpaceToken.t08,
              runSpacing: SpaceToken.t08,
              children: [
                if (showStartAction)
                  _QuickActionPill(
                    icon: LucideIcons.play,
                    label: 'Start Focus',
                    tooltip: 'Start doing',
                    foreground: AppTheme.c.accent,
                    background: AppTheme.c.accent.withValues(alpha: 0.14),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onStartDoing!();
                    },
                  ),
                if (showScheduleAction)
                  _QuickActionPill(
                    icon: LucideIcons.calendar_clock,
                    label: scheduledStart != null
                        ? DaySchedulePlanner.formatTimeOfDay(scheduledStart)
                        : 'Schedule',
                    tooltip: 'Schedule time block',
                    foreground: scheduledStart != null
                        ? AppTheme.c.accent
                        : AppTheme.c.text,
                    background: scheduledStart != null
                        ? AppTheme.c.accent.withValues(alpha: 0.12)
                        : AppTheme.c.subBackground,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onScheduleTap!();
                    },
                  ),
                if (showPushAction)
                  _QuickActionPill(
                    icon: Icons.bolt_rounded,
                    label: widget.isPlanningTomorrow ? 'Tomorrow' : 'Today',
                    tooltip: widget.isPlanningTomorrow
                        ? 'Add to Tomorrow'
                        : 'Add to Today',
                    foreground: AppTheme.c.accent,
                    background: AppTheme.c.accent.withValues(alpha: 0.12),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onPushToToday!();
                    },
                  ),
                if (showLaterAction)
                  _QuickActionPill(
                    icon: Icons.upcoming_rounded,
                    label: 'Move to Later',
                    tooltip: 'Move to Tasks for later',
                    foreground: AppTheme.c.text,
                    background: AppTheme.c.subBackground,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onMoveToLater!();
                    },
                  ),
              ],
            ),
          ],
          Space.y.t16,
          Text(
            'WHEN',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in presets)
                _DetailDateChip(
                  label: preset.label,
                  isSelected: selectedKey == preset.dayKey,
                  onTap: () => setState(() {
                    _scheduledDate =
                        selectedKey == preset.dayKey ? null : preset.date;
                    if (_scheduledDate == null) _reminderTime = null;
                  }),
                ),
            ],
          ),
          Space.y.t08,
          _DetailOptionRow(
            icon: Icons.event_outlined,
            value: _scheduledDate == null
                ? null
                : DateFormat('EEE, MMM d, yyyy').format(_scheduledDate!),
            placeholder: 'Pick a date (or leave as Someday)',
            onTap: _pickDate,
            onClear: () => setState(() {
              _scheduledDate = null;
              _reminderTime = null;
            }),
          ),
          Space.y.t16,
          Text(
            'DURATION (OPTIONAL)',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          _DetailOptionRow(
            icon: Icons.schedule_rounded,
            value: _estimatedMinutes == null
                ? null
                : TaskEstimate.format(_estimatedMinutes!),
            placeholder: 'Set estimated time',
            onTap: () => showTaskEstimateSheet(
              context,
              initialMinutes: _estimatedMinutes,
              onSelected: (minutes) {
                if (mounted) {
                  setState(() => _estimatedMinutes = minutes);
                }
              },
            ),
            onClear: () => setState(() => _estimatedMinutes = null),
          ),
          Space.y.t16,
          Text(
            'REMINDER (OPTIONAL)',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          _DetailOptionRow(
            icon: Icons.notifications_none_rounded,
            value: _reminderTime?.format(context),
            placeholder: 'Set a reminder time',
            onTap: _pickReminderTime,
            onClear: () => setState(() => _reminderTime = null),
          ),
          Space.y.t16,
          Text(
            'CATEGORY (OPTIONAL)',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          _DetailCategoryPicker(
            categories: TaskCategory.mergeAvailable(
              [
                ...widget.availableCategories,
                ?_category,
              ],
              const [],
            ),
            selectedCategory: _category,
            isAddingNew: _isAddingCategory,
            controller: _newCategoryController,
            onSelectCategory: (cat) {
              final currentKey = _category != null
                  ? TaskCategory.normalizeKey(_category!)
                  : null;
              final nextKey = TaskCategory.normalizeKey(cat);
              setState(() {
                _category = currentKey == nextKey ? null : cat;
              });
            },
            onToggleAddNew: () => setState(() {
              _isAddingCategory = !_isAddingCategory;
              if (!_isAddingCategory) _newCategoryController.clear();
            }),
            onChangedNew: () => setState(() {}),
            onSubmitNew: _commitNewCategory,
          ),
          Space.y.t16,
          Text(
            'NOTES',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Container(
            padding: Space.sym(14, 10),
            decoration: BoxDecoration(
              color: AppTheme.c.specBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.c.border, width: 1.2),
            ),
            child: TextField(
              controller: _notesController,
              maxLines: 3,
              maxLength: 1000,
              style: AppText.b1.cl(AppTheme.c.text),
              decoration: InputDecoration(
                hintText: 'Add details, links, or context…',
                hintStyle: AppText.b1.cl(AppTheme.c.subText),
                border: InputBorder.none,
                isDense: true,
                counterText: '',
                contentPadding: Space.z,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final Color foreground;
  final Color background;
  final VoidCallback onTap;

  const _QuickActionPill({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.foreground,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: Space.sym(11, 7),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: foreground),
              Space.x.t04,
              Text(label, style: AppText.l1b.cl(foreground)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailDateChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DetailDateChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppProps.fast,
        padding: Space.sym(10, 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.c.accent.withValues(alpha: 0.14)
              : AppTheme.c.subBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppTheme.c.accent : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: (isSelected ? AppText.l1b : AppText.l1).cl(
            isSelected ? AppTheme.c.accent : AppTheme.c.subText,
          ),
        ),
      ),
    );
  }
}

class _DetailOptionRow extends StatelessWidget {
  final IconData icon;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _DetailOptionRow({
    required this.icon,
    required this.value,
    required this.placeholder,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final hasValue = value != null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(14, 12),
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.c.border, width: 1.2),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: hasValue ? AppTheme.c.accent : AppTheme.c.subText,
            ),
            Space.x.t08,
            Expanded(
              child: Text(
                value ?? placeholder,
                style: AppText.b1.cl(
                  hasValue ? AppTheme.c.text : AppTheme.c.subText,
                ),
              ),
            ),
            if (hasValue)
              GestureDetector(
                onTap: onClear,
                behavior: HitTestBehavior.opaque,
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppTheme.c.subText,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailCategoryPicker extends StatelessWidget {
  final List<String> categories;
  final String? selectedCategory;
  final bool isAddingNew;
  final TextEditingController controller;
  final ValueChanged<String> onSelectCategory;
  final VoidCallback onToggleAddNew;
  final VoidCallback onChangedNew;
  final VoidCallback onSubmitNew;

  const _DetailCategoryPicker({
    required this.categories,
    required this.selectedCategory,
    required this.isAddingNew,
    required this.controller,
    required this.onSelectCategory,
    required this.onToggleAddNew,
    required this.onChangedNew,
    required this.onSubmitNew,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final selectedKey = selectedCategory != null
        ? TaskCategory.normalizeKey(selectedCategory!)
        : null;
    final canCreate = TaskCategory.sanitize(controller.text) != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final cat in categories)
              _DetailCategoryChip(
                label: cat,
                color: TaskCategory.colorFor(cat),
                isSelected: selectedKey == TaskCategory.normalizeKey(cat),
                onTap: () => onSelectCategory(cat),
              ),
            GestureDetector(
              onTap: onToggleAddNew,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: Space.sym(10, 6),
                decoration: BoxDecoration(
                  color: AppTheme.c.subBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.c.border, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isAddingNew ? Icons.close_rounded : Icons.add_rounded,
                      size: 14,
                      color: AppTheme.c.accent,
                    ),
                    Space.x.t04,
                    Text(
                      isAddingNew ? 'Cancel' : 'New category',
                      style: AppText.l1b.cl(AppTheme.c.accent),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (isAddingNew) ...[
          Space.y.t08,
          Container(
            padding: Space.sym(12, 6),
            decoration: BoxDecoration(
              color: AppTheme.c.specBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.c.border, width: 1.2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    maxLength: TaskCategory.maxLength,
                    autofocus: true,
                    style: AppText.b1.cl(AppTheme.c.text),
                    decoration: InputDecoration(
                      hintText: 'Category name…',
                      hintStyle: AppText.b1.cl(AppTheme.c.subText),
                      border: InputBorder.none,
                      isDense: true,
                      counterText: '',
                      contentPadding: Space.v.t04,
                    ),
                    onChanged: (_) => onChangedNew(),
                    onSubmitted: (_) => onSubmitNew(),
                  ),
                ),
                Space.x.t08,
                AppButton(
                  label: 'Add',
                  style: .primary,
                  size: .small,
                  state: canCreate ? .def : .disabled,
                  onTap: onSubmitNew,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DetailCategoryChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _DetailCategoryChip({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppProps.fast,
        padding: Space.sym(10, 6),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : AppTheme.c.subBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            Space.x.t04,
            Text(
              label,
              style: (isSelected ? AppText.l1b : AppText.l1).cl(
                isSelected ? color : AppTheme.c.subText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
