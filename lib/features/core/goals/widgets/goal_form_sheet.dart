import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_category.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/custom_horizon_sheet.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_category_sheet.dart';
import 'package:unbroken_mobile/features/core/tasks/models/upcoming_task.dart';
import 'package:unbroken_mobile/features/core/tasks/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/shared/widgets/animations/animated_checkmark.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

/// Opens a unified create/edit sheet for a [Goal].
Future<void> showGoalFormSheet(
  BuildContext context, {
  Goal? existingGoal,
  GoalHorizonRef? initialHorizon,
  bool isInToday = false,
  required String activeDayKey,
  bool isPlanningTomorrow = false,
  VoidCallback? onPushToToday,
  VoidCallback? onDelete,
  ValueChanged<UpcomingTask>? onToggleSubtask,
  ValueChanged<UpcomingTask>? onPushSubtaskToToday,
  ValueChanged<UpcomingTask>? onDeleteSubtask,
}) {
  final goalsCubit = GoalsCubit.c(context);
  final tasksCubit = TasksCubit.maybeOf(context);
  return showAppModalSheet<void>(
    context,
    builder: (_) {
      final sheet = _GoalFormSheet(
        existingGoal: existingGoal,
        initialHorizon: initialHorizon ??
            (existingGoal != null
                ? GoalHorizonRef.fromGoal(existingGoal)
                : const GoalHorizonRef.weekly()),
        isInToday: isInToday,
        activeDayKey: activeDayKey,
        isPlanningTomorrow: isPlanningTomorrow,
        onPushToToday: onPushToToday,
        onDelete: onDelete,
        onToggleSubtask: onToggleSubtask,
        onPushSubtaskToToday: onPushSubtaskToToday,
        onDeleteSubtask: onDeleteSubtask,
      );
      return MultiBlocProvider(
        providers: [
          BlocProvider<GoalsCubit>.value(value: goalsCubit),
          if (tasksCubit != null) BlocProvider<TasksCubit>.value(value: tasksCubit),
        ],
        child: sheet,
      );
    },
  );
}

class _GoalFormSheet extends StatefulWidget {
  final Goal? existingGoal;
  final GoalHorizonRef initialHorizon;
  final bool isInToday;
  final String activeDayKey;
  final bool isPlanningTomorrow;
  final VoidCallback? onPushToToday;
  final VoidCallback? onDelete;
  final ValueChanged<UpcomingTask>? onToggleSubtask;
  final ValueChanged<UpcomingTask>? onPushSubtaskToToday;
  final ValueChanged<UpcomingTask>? onDeleteSubtask;

  const _GoalFormSheet({
    this.existingGoal,
    required this.initialHorizon,
    required this.isInToday,
    required this.activeDayKey,
    this.isPlanningTomorrow = false,
    this.onPushToToday,
    this.onDelete,
    this.onToggleSubtask,
    this.onPushSubtaskToToday,
    this.onDeleteSubtask,
  });

  @override
  State<_GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<_GoalFormSheet> {
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late TextEditingController _subtaskController;
  late GoalHorizonRef _selectedHorizon;
  String? _category;
  DateTime? _targetDate;
  final List<String> _draftSubtasks = [];
  bool _saving = false;

  bool get _isEditing => widget.existingGoal != null;

  @override
  void initState() {
    super.initState();
    final g = widget.existingGoal;
    _titleController = TextEditingController(text: g?.title ?? '');
    _notesController = TextEditingController(text: g?.notes ?? '');
    _subtaskController = TextEditingController();
    _selectedHorizon = widget.initialHorizon;
    _category = g?.category;
    final key = g?.targetDateKey;
    _targetDate = key == null ? null : DaySettings.startOfDay(key);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  void _pickCategory(List<String> available) {
    showGoalCategorySheet(
      context,
      availableCategories: available,
      selectedCategory: _category,
      onSelected: (cat) {
        if (mounted) {
          setState(() => _category = cat);
        }
      },
    );
  }

  Future<void> _createCustomHorizon() async {
    final created = await showCustomHorizonSheet(context);
    if (created != null && mounted) {
      setState(() => _selectedHorizon = GoalHorizonRef.custom(created.id));
    }
  }

  void _submitSubtask() {
    final text = _subtaskController.text.trim();
    if (text.isEmpty) return;
    final existing = widget.existingGoal;
    if (existing != null) {
      TasksCubit.maybeOf(context)?.addTask(
        title: text,
        sourceGoalId: existing.id,
      );
    } else {
      _draftSubtasks.add(text);
    }
    _subtaskController.clear();
    setState(() {});
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _saving) return;
    setState(() => _saving = true);

    final notes = _notesController.text.trim();
    final dateKey =
        _targetDate == null ? null : DaySettings.dayKey(_targetDate!);
    final goalsCubit = GoalsCubit.c(context);
    final existing = widget.existingGoal;

    if (existing != null) {
      await goalsCubit.updateGoal(
        existing,
        title: title,
        horizon: _selectedHorizon.type,
        customHorizonId: _selectedHorizon.customHorizonId,
        category: _category,
        notes: notes.isEmpty ? null : notes,
        targetDateKey: dateKey,
        clearCategory: _category == null,
        clearNotes: notes.isEmpty,
        clearTargetDate: _targetDate == null,
      );
    } else {
      final created = await goalsCubit.addGoal(
        horizon: _selectedHorizon.type,
        customHorizonId: _selectedHorizon.customHorizonId,
        title: title,
        category: _category,
        notes: notes.isEmpty ? null : notes,
        targetDateKey: dateKey,
      );
      if (created != null && _draftSubtasks.isNotEmpty && mounted) {
        final tasksCubit = TasksCubit.maybeOf(context);
        if (tasksCubit != null) {
          for (final step in _draftSubtasks) {
            await tasksCubit.addTask(
              title: step,
              sourceGoalId: created.id,
            );
          }
        }
      }
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final canSave = _titleController.text.trim().isNotEmpty && !_saving;
    final goalsState = GoalsCubit.c(context, true).state;
    final customHorizons = goalsState.sortedCustomHorizons;
    final availableCategories = [
      ...goalsState.availableCategories,
      if (_category != null &&
          !goalsState.availableCategories.any(
            (c) => GoalCategory.normalizeKey(c) == GoalCategory.normalizeKey(_category!),
          ))
        _category!,
    ];

    final tasksState = TasksCubit.maybeOf(context, true)?.state;
    final subtasks = _isEditing
        ? (tasksState?.tasksForGoal(widget.existingGoal!.id) ?? const [])
        : const <UpcomingTask>[];
    final isDecomposed = _isEditing &&
        (subtasks.length > 1 ||
            (subtasks.length == 1 &&
                (subtasks.first.title.trim().toLowerCase() !=
                        widget.existingGoal!.title.trim().toLowerCase() ||
                    subtasks.first.scheduledDateKey == null)));

    return AppModalBase(
      title: _isEditing ? 'Edit Goal' : 'New Goal',
      scrollable: true,
      actions: [
        AppButton(
          label: _isEditing ? 'Save Changes' : 'Add Goal',
          style: .primary,
          size: .medium,
          mainAxisSize: .max,
          state: canSave ? .def : .disabled,
          onTap: _save,
        ),
        if (_isEditing)
          Row(
            children: [
              if (!widget.existingGoal!.isCompleted &&
                  !isDecomposed &&
                  widget.onPushToToday != null) ...[
                Expanded(
                  child: AppButton(
                    label: widget.isInToday
                        ? (widget.isPlanningTomorrow
                            ? 'In Tomorrow ✓'
                            : 'In Today ✓')
                        : (widget.isPlanningTomorrow
                            ? 'Push to Tomorrow'
                            : 'Push to Today'),
                    style: .creamy,
                    size: .small,
                    mainAxisSize: .max,
                    state: widget.isInToday ? .disabled : .def,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onPushToToday!();
                    },
                  ),
                ),
                Space.x.t08,
              ],
              if (widget.onDelete != null)
                Expanded(
                  child: AppButton(
                    label: 'Delete Goal',
                    style: .error,
                    size: .small,
                    mainAxisSize: .max,
                    onTap: () {
                      Navigator.pop(context);
                      widget.onDelete!();
                    },
                  ),
                ),
            ],
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'TITLE',
            style: AppText.l1b.cl(AppTheme.c.subText).copyWith(letterSpacing: 1.1),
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
              controller: _titleController,
              autofocus: !_isEditing,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              style: AppText.b1b.cl(AppTheme.c.text),
              decoration: InputDecoration(
                hintText: 'What do you want to achieve?',
                hintStyle: AppText.b1.cl(AppTheme.c.subText),
                border: InputBorder.none,
                isDense: true,
                counterText: '',
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Space.y.t16,
          Text(
            'HORIZON',
            style: AppText.l1b.cl(AppTheme.c.subText).copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          _HorizonSelectorRow(
            selected: _selectedHorizon,
            customHorizons: customHorizons,
            onSelect: (ref) => setState(() => _selectedHorizon = ref),
            onAddCustom: _createCustomHorizon,
          ),
          Space.y.t16,
          Row(
            children: [
              Expanded(
                child: _MetadataPickerButton(
                  icon: Icons.label_outline_rounded,
                  label: _category ?? 'Category',
                  isSet: _category != null,
                  accentColor: _category != null
                      ? GoalCategory.colorFor(_category!)
                      : AppTheme.c.subText,
                  onTap: () => _pickCategory(availableCategories),
                  onClear: _category != null
                      ? () => setState(() => _category = null)
                      : null,
                ),
              ),
              Space.x.t08,
              Expanded(
                child: _MetadataPickerButton(
                  icon: Icons.event_outlined,
                  label: _targetDate == null
                      ? 'Target date'
                      : DateFormat('MMM d').format(_targetDate!),
                  isSet: _targetDate != null,
                  accentColor: _targetDate != null
                      ? AppTheme.c.accent
                      : AppTheme.c.subText,
                  onTap: _pickDate,
                  onClear: _targetDate != null
                      ? () => setState(() => _targetDate = null)
                      : null,
                ),
              ),
            ],
          ),
          Space.y.t16,
          _GoalStepsSection(
            isEditing: _isEditing,
            subtasks: subtasks,
            draftSubtasks: _draftSubtasks,
            activeDayKey: widget.activeDayKey,
            isPlanningTomorrow: widget.isPlanningTomorrow,
            controller: _subtaskController,
            onSubmitSubtask: _submitSubtask,
            onToggleSubtask: widget.onToggleSubtask,
            onPushSubtaskToToday: widget.onPushSubtaskToToday,
            onDeleteSubtask: widget.onDeleteSubtask,
            onRemoveDraft: (idx) =>
                setState(() => _draftSubtasks.removeAt(idx)),
            onInputChanged: () => setState(() {}),
          ),
          Space.y.t16,
          Text(
            'NOTES',
            style: AppText.l1b.cl(AppTheme.c.subText).copyWith(letterSpacing: 1.1),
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
                hintText: 'Add context, milestones, or links…',
                hintStyle: AppText.b1.cl(AppTheme.c.subText),
                border: InputBorder.none,
                isDense: true,
                counterText: '',
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizonSelectorRow extends StatelessWidget {
  final GoalHorizonRef selected;
  final List<CustomGoalHorizon> customHorizons;
  final ValueChanged<GoalHorizonRef> onSelect;
  final VoidCallback onAddCustom;

  const _HorizonSelectorRow({
    required this.selected,
    required this.customHorizons,
    required this.onSelect,
    required this.onAddCustom,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _HorizonChoiceChip(
          label: 'This Week',
          icon: GoalHorizonStyle.weeklyIcon,
          color: GoalHorizonStyle.colorForHex(GoalHorizonStyle.weeklyColorHex),
          isSelected: selected == const GoalHorizonRef.weekly(),
          onTap: () => onSelect(const GoalHorizonRef.weekly()),
        ),
        _HorizonChoiceChip(
          label: 'This Month',
          icon: GoalHorizonStyle.monthlyIcon,
          color: GoalHorizonStyle.colorForHex(GoalHorizonStyle.monthlyColorHex),
          isSelected: selected == const GoalHorizonRef.monthly(),
          onTap: () => onSelect(const GoalHorizonRef.monthly()),
        ),
        for (final custom in customHorizons)
          _HorizonChoiceChip(
            label: custom.name,
            icon: GoalHorizonStyle.iconFor(custom.iconKey),
            color: GoalHorizonStyle.colorForHex(custom.colorHex),
            isSelected: selected == GoalHorizonRef.custom(custom.id),
            onTap: () => onSelect(GoalHorizonRef.custom(custom.id)),
          ),
        _AddCustomHorizonChip(onTap: onAddCustom),
      ],
    );
  }
}

class _HorizonChoiceChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _HorizonChoiceChip({
    required this.label,
    required this.icon,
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
        padding: Space.sym(10, 7),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : AppTheme.c.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? color : AppTheme.c.subText,
            ),
            Space.xf(6),
            Text(
              label,
              style: (isSelected ? AppText.l1b : AppText.l1).cl(
                isSelected ? color : AppTheme.c.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCustomHorizonChip extends StatelessWidget {
  final VoidCallback onTap;

  const _AddCustomHorizonChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(10, 7),
        decoration: BoxDecoration(
          color: AppTheme.c.subBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.c.border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 14, color: AppTheme.c.accent),
            Space.x.t04,
            Text('Custom', style: AppText.l1b.cl(AppTheme.c.accent)),
          ],
        ),
      ),
    );
  }
}

class _MetadataPickerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSet;
  final Color accentColor;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _MetadataPickerButton({
    required this.icon,
    required this.label,
    required this.isSet,
    required this.accentColor,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: Space.sym(12, 10),
        decoration: BoxDecoration(
          color: isSet
              ? accentColor.withValues(alpha: 0.1)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSet ? accentColor : AppTheme.c.border,
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: accentColor),
            Space.x.t08,
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (isSet ? AppText.b2b : AppText.b2).cl(
                  isSet ? accentColor : AppTheme.c.subText,
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                behavior: HitTestBehavior.opaque,
                child: Icon(Icons.close_rounded, size: 15, color: accentColor),
              ),
          ],
        ),
      ),
    );
  }
}

class _GoalStepsSection extends StatelessWidget {
  final bool isEditing;
  final List<UpcomingTask> subtasks;
  final List<String> draftSubtasks;
  final String activeDayKey;
  final bool isPlanningTomorrow;
  final TextEditingController controller;
  final VoidCallback onSubmitSubtask;
  final ValueChanged<UpcomingTask>? onToggleSubtask;
  final ValueChanged<UpcomingTask>? onPushSubtaskToToday;
  final ValueChanged<UpcomingTask>? onDeleteSubtask;
  final ValueChanged<int> onRemoveDraft;
  final VoidCallback onInputChanged;

  const _GoalStepsSection({
    required this.isEditing,
    required this.subtasks,
    required this.draftSubtasks,
    required this.activeDayKey,
    required this.isPlanningTomorrow,
    required this.controller,
    required this.onSubmitSubtask,
    this.onToggleSubtask,
    this.onPushSubtaskToToday,
    this.onDeleteSubtask,
    required this.onRemoveDraft,
    required this.onInputChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final doneCount = subtasks.where((t) => t.isCompleted).length;
    final canAdd = controller.text.trim().isNotEmpty;
    final headerText = isEditing && subtasks.isNotEmpty
        ? 'TASKS ($doneCount/${subtasks.length})'
        : (!isEditing && draftSubtasks.isNotEmpty
            ? 'TASKS (${draftSubtasks.length})'
            : 'TASKS (OPTIONAL STEPS)');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              headerText,
              style: AppText.l1b
                  .cl(AppTheme.c.subText)
                  .copyWith(letterSpacing: 1.1),
            ),
            if (isEditing && subtasks.isNotEmpty)
              Text(
                'Push steps to Today',
                style: AppText.l1.cl(AppTheme.c.subText),
              ),
          ],
        ),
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
                  maxLength: 300,
                  textInputAction: TextInputAction.done,
                  style: AppText.b1.cl(AppTheme.c.text),
                  decoration: InputDecoration(
                    hintText: 'Add a step / task…',
                    hintStyle: AppText.b1.cl(AppTheme.c.subText),
                    border: InputBorder.none,
                    isDense: true,
                    counterText: '',
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => onInputChanged(),
                  onSubmitted: (_) => onSubmitSubtask(),
                ),
              ),
              Space.x.t08,
              GestureDetector(
                onTap: canAdd ? onSubmitSubtask : null,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: Space.sym(10, 6),
                  decoration: BoxDecoration(
                    color: canAdd
                        ? AppTheme.c.accent
                        : AppTheme.c.subBackground,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: canAdd ? AppTheme.c.onAccent : AppTheme.c.subText,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isEditing && subtasks.isNotEmpty) ...[
          Space.y.t08,
          for (var i = 0; i < subtasks.length; i++) ...[
            if (i > 0) Space.yf(6),
            _SheetSubtaskRow(
              task: subtasks[i],
              isInToday: subtasks[i].scheduledDateKey == activeDayKey,
              isPlanningTomorrow: isPlanningTomorrow,
              onToggle: onToggleSubtask == null
                  ? null
                  : () => onToggleSubtask!(subtasks[i]),
              onPushToToday: onPushSubtaskToToday == null
                  ? null
                  : () => onPushSubtaskToToday!(subtasks[i]),
              onDelete: onDeleteSubtask == null
                  ? null
                  : () => onDeleteSubtask!(subtasks[i]),
            ),
          ],
        ] else if (!isEditing && draftSubtasks.isNotEmpty) ...[
          Space.y.t08,
          for (var i = 0; i < draftSubtasks.length; i++) ...[
            if (i > 0) Space.yf(6),
            _DraftSubtaskRow(
              title: draftSubtasks[i],
              onRemove: () => onRemoveDraft(i),
            ),
          ],
        ],
      ],
    );
  }
}

class _DraftSubtaskRow extends StatelessWidget {
  final String title;
  final VoidCallback onRemove;

  const _DraftSubtaskRow({required this.title, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.sym(10, 8),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Row(
        children: [
          Icon(
            Icons.radio_button_unchecked_rounded,
            size: 16,
            color: AppTheme.c.subText,
          ),
          Space.x.t08,
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.b2.cl(AppTheme.c.text),
            ),
          ),
          GestureDetector(
            onTap: onRemove,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: Space.a.t04,
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: AppTheme.c.subText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetSubtaskRow extends StatelessWidget {
  final UpcomingTask task;
  final bool isInToday;
  final bool isPlanningTomorrow;
  final VoidCallback? onToggle;
  final VoidCallback? onPushToToday;
  final VoidCallback? onDelete;

  const _SheetSubtaskRow({
    required this.task,
    required this.isInToday,
    required this.isPlanningTomorrow,
    this.onToggle,
    this.onPushToToday,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final scheduleLabel = _scheduleTag(task);
    final pillColor = isInToday ? AppTheme.c.success : AppTheme.c.accent;
    final pillLabel = isInToday
        ? (isPlanningTomorrow ? 'In Tomorrow ✓' : 'In Today ✓')
        : (isPlanningTomorrow ? 'Tomorrow' : 'Today');

    return Container(
      padding: Space.sym(10, 8),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              onToggle?.call();
            },
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: AppProps.fast,
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: task.isCompleted ? AppTheme.c.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color:
                      task.isCompleted ? AppTheme.c.accent : AppTheme.c.subText,
                  width: 1.5,
                ),
              ),
              child: AppAnimatedCheckmark(
                checked: task.isCompleted,
                size: 13,
                color: AppTheme.c.onAccent,
              ),
            ),
          ),
          Space.x.t08,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.b2
                      .cl(task.isCompleted
                          ? AppTheme.c.subText
                          : AppTheme.c.text)
                      .copyWith(
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: AppTheme.c.subText,
                      ),
                ),
                if (scheduleLabel != null && !isInToday) ...[
                  Space.yf(2),
                  Text(
                    scheduleLabel,
                    style: AppText.l1
                        .cl(AppTheme.c.subText)
                        .copyWith(fontSize: 10),
                  ),
                ],
              ],
            ),
          ),
          if (!task.isCompleted && onPushToToday != null) ...[
            Space.x.t08,
            GestureDetector(
              onTap: isInToday ? null : onPushToToday,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: Space.sym(7, 3),
                decoration: BoxDecoration(
                  color: pillColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  pillLabel,
                  style: AppText.l1b.cl(pillColor).copyWith(fontSize: 10.5),
                ),
              ),
            ),
          ],
          if (onDelete != null) ...[
            Space.x.t04,
            GestureDetector(
              onTap: onDelete,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: Space.a.t04,
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppTheme.c.subText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String? _scheduleTag(UpcomingTask task) {
    final key = task.scheduledDateKey;
    if (key == null) return null;
    final parsed = DaySettings.startOfDay(key);
    if (parsed == null) return null;
    return DateFormat('MMM d').format(parsed);
  }
}
