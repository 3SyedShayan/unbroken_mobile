import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/active_task/models/active_task_session.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';
import 'package:unbroken_mobile/shared/widgets/forms/chips/app_choice_chip.dart';
import 'package:unbroken_mobile/shared/widgets/headless/app_touch.dart';

typedef StartDoingSelection = ({
  int? durationMinutes,
  TimerCompletionAlert completionAlert,
});

/// Presents a bottom sheet allowing the user to pin a daily task as
/// "Currently Doing", optionally attach a countdown timer, and pick whether
/// timer completion fires a Notification or a ringing Alarm.
Future<StartDoingSelection?> showStartDoingSheet(
  BuildContext context, {
  required String taskTitle,
  int? initialEstimatedMinutes,
  String? currentlyDoingTitle,
  TimerCompletionAlert initialAlert = TimerCompletionAlert.notification,
}) {
  return showAppModalSheet<StartDoingSelection>(
    context,
    builder: (_) => _StartDoingSheetBody(
      taskTitle: taskTitle,
      initialEstimatedMinutes: initialEstimatedMinutes,
      currentlyDoingTitle: currentlyDoingTitle,
      initialAlert: initialAlert,
    ),
  );
}

class _StartDoingSheetBody extends StatefulWidget {
  final String taskTitle;
  final int? initialEstimatedMinutes;
  final String? currentlyDoingTitle;
  final TimerCompletionAlert initialAlert;

  const _StartDoingSheetBody({
    required this.taskTitle,
    required this.initialEstimatedMinutes,
    required this.currentlyDoingTitle,
    required this.initialAlert,
  });

  @override
  State<_StartDoingSheetBody> createState() => _StartDoingSheetBodyState();
}

class _StartDoingSheetBodyState extends State<_StartDoingSheetBody> {
  static const List<int> _presets = [5, 10, 15, 25, 30, 45, 60, 90, 120];

  int? _selectedMinutes;
  bool _isCustomMode = false;
  late TimerCompletionAlert _completionAlert;
  late final TextEditingController _customController;

  @override
  void initState() {
    super.initState();
    _completionAlert = widget.initialAlert;
    final initial = TaskEstimate.sanitize(widget.initialEstimatedMinutes);
    if (initial != null) {
      _selectedMinutes = initial;
      _isCustomMode = !_presets.contains(initial);
    }
    _customController = TextEditingController(
      text: _isCustomMode && _selectedMinutes != null
          ? _selectedMinutes.toString()
          : '',
    );
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  int? get _effectiveMinutes {
    if (!_isCustomMode) return _selectedMinutes;
    final parsed = int.tryParse(_customController.text.trim());
    return TaskEstimate.sanitize(parsed);
  }

  bool get _hasTimer => _effectiveMinutes != null;

  void _selectNoTimer() {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMinutes = null;
      _isCustomMode = false;
    });
  }

  void _selectPreset(int minutes) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMinutes = minutes;
      _isCustomMode = false;
    });
  }

  void _selectCustom() {
    HapticFeedback.selectionClick();
    setState(() {
      _isCustomMode = true;
      if (_customController.text.trim().isEmpty) {
        _customController.text = (_selectedMinutes ?? 20).toString();
      }
    });
  }

  void _submit() {
    if (_isCustomMode && _effectiveMinutes == null) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop<StartDoingSelection>((
      durationMinutes: _effectiveMinutes,
      completionAlert: _completionAlert,
    ));
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final minutes = _effectiveMinutes;
    final canStart = !_isCustomMode || minutes != null;
    final startLabel = minutes != null
        ? 'Start Doing · ${TaskEstimate.format(minutes)}'
        : 'Start Doing';

    return AppModalBase(
      icon: Icon(LucideIcons.play, color: AppTheme.c.accent),
      title: 'Start doing this task',
      subtitle: widget.taskTitle,
      scrollable: true,
      actions: [
        AppButton(
          label: startLabel,
          icon: LucideIcons.play,
          style: .primary,
          size: .medium,
          borderRadius: .rounded,
          state: canStart ? .def : .disabled,
          mainAxisSize: .max,
          onTap: _submit,
        ),
        AppButton(
          label: 'Cancel',
          style: .creamy,
          size: .medium,
          borderRadius: .rounded,
          mainAxisSize: .max,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.currentlyDoingTitle != null) ...[
            _SwitchingNotice(currentTitle: widget.currentlyDoingTitle!),
            Space.y.t16,
          ],
          Text(
            'HOW LONG WILL IT TAKE?',
            style: AppText.l1b.cl(AppTheme.c.subText).copyWith(
              letterSpacing: 0.7,
            ),
          ),
          Space.y.t08,
          Wrap(
            spacing: SpaceToken.t08,
            runSpacing: SpaceToken.t08,
            children: [
              AppChoiceChip(
                label: const Text('No timer'),
                selected: !_isCustomMode && _selectedMinutes == null,
                selectedColor: AppTheme.c.accent,
                onSelected: (_) => _selectNoTimer(),
              ),
              for (final preset in _presets)
                AppChoiceChip(
                  label: Text(TaskEstimate.format(preset)),
                  selected: !_isCustomMode && _selectedMinutes == preset,
                  selectedColor: AppTheme.c.accent,
                  onSelected: (_) => _selectPreset(preset),
                ),
              AppChoiceChip(
                label: const Text('Custom'),
                selected: _isCustomMode,
                selectedColor: AppTheme.c.accent,
                onSelected: (_) => _selectCustom(),
              ),
            ],
          ),
          if (_isCustomMode) ...[
            Space.y.t12,
            _CustomMinutesRow(
              controller: _customController,
              onChanged: () => setState(() {}),
            ),
          ],
          AnimatedSize(
            duration: AppProps.fast,
            curve: Curves.easeInOutCubic,
            child: _hasTimer
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Space.y.t20,
                      Text(
                        'WHEN THE TIMER COMPLETES',
                        style: AppText.l1b.cl(AppTheme.c.subText).copyWith(
                          letterSpacing: 0.7,
                        ),
                      ),
                      Space.y.t08,
                      Row(
                        children: [
                          Expanded(
                            child: _CompletionModeTile(
                              icon: LucideIcons.bell,
                              title: 'Notification',
                              subtitle: 'Alert & banner',
                              selected:
                                  _completionAlert ==
                                  TimerCompletionAlert.notification,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(
                                  () => _completionAlert =
                                      TimerCompletionAlert.notification,
                                );
                              },
                            ),
                          ),
                          Space.x.t12,
                          Expanded(
                            child: _CompletionModeTile(
                              icon: LucideIcons.alarm_clock,
                              title: 'Alarm',
                              subtitle: 'Ringing alert',
                              selected:
                                  _completionAlert ==
                                  TimerCompletionAlert.alarm,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(
                                  () => _completionAlert =
                                      TimerCompletionAlert.alarm,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
          Space.y.t12,
          Row(
            children: [
              Icon(
                LucideIcons.pin,
                size: 13,
                color: AppTheme.c.subText,
              ),
              Space.x.t08,
              Expanded(
                child: Text(
                  'Pinned as a persistent notification until you finish or stop.',
                  style: AppText.l1.cl(AppTheme.c.subText),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SwitchingNotice extends StatelessWidget {
  final String currentTitle;

  const _SwitchingNotice({required this.currentTitle});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
      decoration: BoxDecoration(
        color: AppTheme.c.warning.withValues(alpha: 0.12),
        borderRadius: AppProps.radiusMd.radius(),
        border: Border.all(
          color: AppTheme.c.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.repeat, size: 15, color: AppTheme.c.warning),
          Space.x.t08,
          Expanded(
            child: Text(
              'Will switch from "$currentTitle" (only one active task at a time).',
              style: AppText.l1.cl(AppTheme.c.text),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomMinutesRow extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _CustomMinutesRow({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.sym(SpaceToken.t12, SpaceToken.t08),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: AppProps.radiusMd.radius(),
        border: Border.all(color: AppTheme.c.border),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.timer, size: 16, color: AppTheme.c.accent),
          Space.x.t08,
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              style: AppText.b1b.cl(AppTheme.c.text),
              decoration: InputDecoration(
                hintText: 'Enter minutes (1–1440)',
                hintStyle: AppText.b2.cl(AppTheme.c.subText),
                border: InputBorder.none,
                isDense: true,
                contentPadding: Space.z,
              ),
              onChanged: (_) => onChanged(),
            ),
          ),
          Text('min', style: AppText.b2.cl(AppTheme.c.subText)),
        ],
      ),
    );
  }
}

class _CompletionModeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _CompletionModeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final accent = AppTheme.c.accent;
    return AppTouch(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppProps.fast,
        padding: Space.sym(SpaceToken.t12, SpaceToken.t12),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.12)
              : AppTheme.c.specBackground,
          borderRadius: AppProps.radiusLg.radius(),
          border: Border.all(
            color: selected ? accent : AppTheme.c.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? accent : AppTheme.c.subText,
            ),
            Space.x.t08,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppText.b2b.cl(
                      selected ? accent : AppTheme.c.text,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Space.yf(2),
                  Text(
                    subtitle,
                    style: AppText.l1.cl(AppTheme.c.subText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
