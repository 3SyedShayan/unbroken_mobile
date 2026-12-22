import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_horizon_style.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_period_helper.dart';
import 'package:unbroken_mobile/features/core/goals/models/custom_goal_horizon.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/features/core/goals/widgets/goal_horizon_badge.dart';
import 'package:unbroken_mobile/features/support/settings/models/day_settings.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/alerts/app_alert_base.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

/// Opens the Custom Horizon creation/editing sheet.
///
/// Returns the created/updated [CustomGoalHorizon], or `null` if dismissed/deleted.
Future<CustomGoalHorizon?> showCustomHorizonSheet(
  BuildContext context, {
  CustomGoalHorizon? existing,
  int linkedGoalCount = 0,
  VoidCallback? onDeleted,
}) {
  final goalsCubit = GoalsCubit.c(context);
  return showAppModalSheet<CustomGoalHorizon?>(
    context,
    builder: (_) => _CustomHorizonSheet(
      goalsCubit: goalsCubit,
      existing: existing,
      linkedGoalCount: linkedGoalCount,
      onDeleted: onDeleted,
    ),
  );
}

class _CustomHorizonSheet extends StatefulWidget {
  final GoalsCubit goalsCubit;
  final CustomGoalHorizon? existing;
  final int linkedGoalCount;
  final VoidCallback? onDeleted;

  const _CustomHorizonSheet({
    required this.goalsCubit,
    this.existing,
    required this.linkedGoalCount,
    this.onDeleted,
  });

  @override
  State<_CustomHorizonSheet> createState() => _CustomHorizonSheetState();
}

class _CustomHorizonSheetState extends State<_CustomHorizonSheet> {
  late TextEditingController _nameController;
  late DateTime _startDate;
  late DateTime _endDate;
  late String _iconKey;
  late String _colorHex;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _nameController = TextEditingController(text: existing?.name ?? '');
    _startDate = (existing != null
            ? DaySettings.startOfDay(existing.startDateKey)
            : null) ??
        today;
    _endDate = (existing != null
            ? DaySettings.startOfDay(existing.endDateKey)
            : null) ??
        DateTime(today.year, today.month, today.day + 89);
    if (_endDate.isBefore(_startDate)) {
      _endDate = _startDate;
    }
    _iconKey = existing?.iconKey ?? GoalHorizonStyle.defaultCustomIconKey;
    _colorHex = existing?.colorHex ?? GoalHorizonStyle.defaultCustomColorHex;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = picked;
      if (_endDate.isBefore(_startDate)) {
        _endDate = _startDate;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isBefore(_startDate) ? _startDate : _endDate,
      firstDate: _startDate,
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null || !mounted) return;
    setState(() => _endDate = picked);
  }

  void _applyPreset(HorizonTimelinePreset preset) {
    setState(() {
      _startDate = preset.startDate;
      _endDate = preset.endDate;
    });
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;

    setState(() => _saving = true);
    final startKey = DaySettings.dayKey(_startDate);
    final endKey = DaySettings.dayKey(_endDate);

    if (_isEditing) {
      final updated = widget.existing!.copyWith(
        name: name.length > 60 ? name.substring(0, 60) : name,
        startDateKey: startKey,
        endDateKey: endKey,
        iconKey: _iconKey,
        colorHex: _colorHex,
      );
      await widget.goalsCubit.updateCustomHorizon(updated);
      if (mounted) Navigator.pop(context, updated);
    } else {
      final created = await widget.goalsCubit.createCustomHorizon(
        name: name,
        startDateKey: startKey,
        endDateKey: endKey,
        iconKey: _iconKey,
        colorHex: _colorHex,
      );
      if (mounted) Navigator.pop(context, created);
    }
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null) return;

    if (widget.linkedGoalCount == 0) {
      await showAppAlert<void>(
        context,
        routeName: 'delete_horizon',
        icon: Icon(Icons.delete_outline_rounded, color: AppTheme.c.error),
        title: 'Delete "${existing.name}"?',
        subtitle: 'This horizon has no goals.',
        actions: [
          AppAlertAction(
            label: 'Cancel',
            onTap: () => Navigator.pop(context),
          ),
          AppAlertAction(
            label: 'Delete',
            isDestructive: true,
            onTap: () {
              Navigator.pop(context);
              widget.goalsCubit.deleteCustomHorizon(
                existing.id,
                moveGoalsToMonthly: false,
              );
              if (mounted) {
                Navigator.pop(context, null);
                widget.onDeleted?.call();
              }
            },
          ),
        ],
      );
      return;
    }

    await showAppAlert<void>(
      context,
      routeName: 'delete_horizon_with_goals',
      icon: Icon(Icons.delete_outline_rounded, color: AppTheme.c.error),
      title: 'Delete "${existing.name}"?',
      subtitle:
          'This horizon has ${widget.linkedGoalCount} ${widget.linkedGoalCount == 1 ? 'goal' : 'goals'}. What would you like to do with them?',
      actions: [
        AppAlertAction(
          label: 'Move to This Month',
          onTap: () {
            Navigator.pop(context);
            widget.goalsCubit.deleteCustomHorizon(
              existing.id,
              moveGoalsToMonthly: true,
            );
            if (mounted) {
              Navigator.pop(context, null);
              widget.onDeleted?.call();
            }
          },
        ),
        AppAlertAction(
          label: 'Delete Horizon & Goals',
          isDestructive: true,
          onTap: () {
            Navigator.pop(context);
            widget.goalsCubit.deleteCustomHorizon(
              existing.id,
              moveGoalsToMonthly: false,
            );
            if (mounted) {
              Navigator.pop(context, null);
              widget.onDeleted?.call();
            }
          },
        ),
        AppAlertAction(
          label: 'Cancel',
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final presets = GoalPeriodHelper.customPresets(today);
    final color = GoalHorizonStyle.colorForHex(_colorHex);
    final canSave = _nameController.text.trim().isNotEmpty && !_saving;

    return AppModalBase(
      icon: GoalHorizonBadge(
        icon: GoalHorizonStyle.iconFor(_iconKey),
        color: color,
        size: 36,
      ),
      title: _isEditing ? 'Edit Horizon' : 'New Custom Horizon',
      subtitle: 'Set a custom timeline for longer sprints or milestones.',
      scrollable: true,
      actions: [
        AppButton(
          label: _isEditing ? 'Save Horizon' : 'Create Horizon',
          style: .primary,
          size: .medium,
          mainAxisSize: .max,
          state: canSave ? .def : .disabled,
          onTap: _save,
        ),
        if (_isEditing)
          AppButton(
            label: 'Delete Horizon',
            style: .error,
            size: .small,
            mainAxisSize: .max,
            onTap: _confirmDelete,
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'NAME',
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
              controller: _nameController,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              style: AppText.b1b.cl(AppTheme.c.text),
              decoration: InputDecoration(
                hintText: 'e.g. Q2 Launch, Summer Prep, 2026',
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
            'TIMELINE',
            style: AppText.l1b.cl(AppTheme.c.subText).copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < presets.length; i++) ...[
                  if (i > 0) Space.x.t08,
                  _TimelinePresetChip(
                    label: presets[i].label,
                    isSelected: DaySettings.dayKey(_startDate) ==
                            DaySettings.dayKey(presets[i].startDate) &&
                        DaySettings.dayKey(_endDate) ==
                            DaySettings.dayKey(presets[i].endDate),
                    color: color,
                    onTap: () => _applyPreset(presets[i]),
                  ),
                ],
              ],
            ),
          ),
          Space.y.t08,
          Row(
            children: [
              Expanded(
                child: _DatePickTile(
                  label: 'Start',
                  date: _startDate,
                  onTap: _pickStartDate,
                ),
              ),
              Space.x.t08,
              Expanded(
                child: _DatePickTile(
                  label: 'End',
                  date: _endDate,
                  onTap: _pickEndDate,
                ),
              ),
            ],
          ),
          Space.y.t16,
          Text(
            'COLOR',
            style: AppText.l1b.cl(AppTheme.c.subText).copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final hex in GoalHorizonStyle.colorPalette)
                _ColorDotOption(
                  hex: hex,
                  isSelected: hex.toUpperCase() == _colorHex.toUpperCase(),
                  onTap: () => setState(() => _colorHex = hex),
                ),
            ],
          ),
          Space.y.t16,
          Text(
            'ICON',
            style: AppText.l1b.cl(AppTheme.c.subText).copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final key in GoalHorizonStyle.iconKeys)
                _IconCircleOption(
                  icon: GoalHorizonStyle.iconFor(key),
                  color: color,
                  isSelected: key == _iconKey,
                  onTap: () => setState(() => _iconKey = key),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimelinePresetChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _TimelinePresetChip({
    required this.label,
    required this.isSelected,
    required this.color,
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
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isSelected ? color : AppTheme.c.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: (isSelected ? AppText.l1b : AppText.l1).cl(
            isSelected ? color : AppTheme.c.subText,
          ),
        ),
      ),
    );
  }
}

class _DatePickTile extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  const _DatePickTile({
    required this.label,
    required this.date,
    required this.onTap,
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
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.c.border, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.l1.cl(AppTheme.c.subText)),
            Space.yf(2),
            Text(
              DateFormat('MMM d, y').format(date),
              style: AppText.b2b.cl(AppTheme.c.text),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDotOption extends StatelessWidget {
  final String hex;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorDotOption({
    required this.hex,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final color = GoalHorizonStyle.colorForHex(hex);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppProps.fast,
        width: 32,
        height: 32,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

class _IconCircleOption extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _IconCircleOption({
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
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? color : AppTheme.c.specBackground,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? color : AppTheme.c.border,
            width: 1.2,
          ),
        ),
        child: Icon(
          icon,
          size: 19,
          color: isSelected ? Colors.white : AppTheme.c.subText,
        ),
      ),
    );
  }
}
