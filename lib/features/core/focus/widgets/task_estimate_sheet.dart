import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/focus/domain/task_estimate.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/design/modals/app_modal_base.dart';

Future<void> showTaskEstimateSheet(
  BuildContext context, {
  int? initialMinutes,
  required ValueChanged<int?> onSelected,
}) {
  return showAppModalSheet<void>(
    context,
    builder: (_) => _TaskEstimateSheet(
      initialMinutes: initialMinutes,
      onSelected: onSelected,
    ),
  );
}

class _TaskEstimateSheet extends StatefulWidget {
  final int? initialMinutes;
  final ValueChanged<int?> onSelected;

  const _TaskEstimateSheet({
    required this.initialMinutes,
    required this.onSelected,
  });

  @override
  State<_TaskEstimateSheet> createState() => _TaskEstimateSheetState();
}

class _TaskEstimateSheetState extends State<_TaskEstimateSheet> {
  late final TextEditingController _hoursController;
  late final TextEditingController _minutesController;

  @override
  void initState() {
    super.initState();
    final initial = TaskEstimate.sanitize(widget.initialMinutes);
    final hours = initial != null ? initial ~/ 60 : 0;
    final mins = initial != null ? initial % 60 : 0;
    _hoursController = TextEditingController(text: hours > 0 ? '$hours' : '');
    _minutesController = TextEditingController(text: mins > 0 ? '$mins' : '');
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  int? get _customTotalMinutes {
    final hours = int.tryParse(_hoursController.text.trim()) ?? 0;
    final mins = int.tryParse(_minutesController.text.trim()) ?? 0;
    final total = (hours * 60) + mins;
    if (total < TaskEstimate.minMinutes || total > TaskEstimate.maxMinutes) {
      return null;
    }
    return total;
  }

  void _selectAndClose(int? minutes) {
    widget.onSelected(TaskEstimate.sanitize(minutes));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final customTotal = _customTotalMinutes;
    final current = TaskEstimate.sanitize(widget.initialMinutes);

    return AppModalBase(
      icon: Icon(Icons.schedule_rounded, color: AppTheme.c.accent),
      title: 'Estimated Time',
      subtitle: 'Pick a quick estimate or enter a custom duration.',
      scrollable: true,
      actions: [
        if (current != null)
          AppButton(
            label: 'Remove estimate',
            style: .creamy,
            size: .small,
            mainAxisSize: .max,
            onTap: () => _selectAndClose(null),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'QUICK PICK',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in TaskEstimate.quickPresets)
                _EstimatePresetChip(
                  minutes: preset,
                  isSelected: current == preset,
                  onTap: () => _selectAndClose(preset),
                ),
            ],
          ),
          Space.y.t20,
          Text(
            'CUSTOM',
            style: AppText.l1b
                .cl(AppTheme.c.subText)
                .copyWith(letterSpacing: 1.1),
          ),
          Space.y.t08,
          Row(
            children: [
              Expanded(
                child: _DurationNumberInput(
                  controller: _hoursController,
                  unitLabel: 'hr',
                  hintText: '0',
                  maxLength: 2,
                  onChanged: () => setState(() {}),
                  onSubmitted: () {
                    if (_customTotalMinutes != null) {
                      _selectAndClose(_customTotalMinutes);
                    }
                  },
                ),
              ),
              Space.x.t08,
              Expanded(
                child: _DurationNumberInput(
                  controller: _minutesController,
                  unitLabel: 'min',
                  hintText: '0',
                  maxLength: 3,
                  onChanged: () => setState(() {}),
                  onSubmitted: () {
                    if (_customTotalMinutes != null) {
                      _selectAndClose(_customTotalMinutes);
                    }
                  },
                ),
              ),
              Space.x.t08,
              AppButton(
                label: 'Apply',
                style: .primary,
                size: .small,
                state: customTotal != null ? .def : .disabled,
                onTap: () {
                  if (customTotal != null) {
                    _selectAndClose(customTotal);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EstimatePresetChip extends StatelessWidget {
  final int minutes;
  final bool isSelected;
  final VoidCallback onTap;

  const _EstimatePresetChip({
    required this.minutes,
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
        padding: Space.sym(12, 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.c.accent.withValues(alpha: 0.14)
              : AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppTheme.c.accent : AppTheme.c.border,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.schedule_rounded,
              size: 13,
              color: isSelected ? AppTheme.c.accent : AppTheme.c.subText,
            ),
            Space.x.t04,
            Text(
              TaskEstimate.format(minutes),
              style: (isSelected ? AppText.b2b : AppText.b2).cl(
                isSelected ? AppTheme.c.accent : AppTheme.c.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DurationNumberInput extends StatelessWidget {
  final TextEditingController controller;
  final String unitLabel;
  final String hintText;
  final int maxLength;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  const _DurationNumberInput({
    required this.controller,
    required this.unitLabel,
    required this.hintText,
    required this.maxLength,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Container(
      padding: Space.sym(12, 8),
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.c.border, width: 1.2),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(maxLength),
              ],
              style: AppText.b1b.cl(AppTheme.c.text),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: AppText.b1.cl(AppTheme.c.subText),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (_) => onChanged(),
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
          Space.x.t04,
          Text(
            unitLabel,
            style: AppText.b2.cl(AppTheme.c.subText),
          ),
        ],
      ),
    );
  }
}
