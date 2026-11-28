import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/habits/models/habit.dart';
import 'package:unbroken_mobile/features/core/habits/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';

part '_state.dart';
part 'static/_form_keys.dart';
part 'widgets/_color_picker_row.dart';
part 'widgets/_emoji_picker_grid.dart';
part 'widgets/_form_header.dart';
part 'widgets/_preview_tile.dart';

class HabitFormScreen extends StatelessWidget {
  final Habit? habit; // null for create, non-null for edit

  const HabitFormScreen({super.key, this.habit});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(habit: habit),
      child: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final screenState = _ScreenState.s(context, true);
    final activeColor = HabitPalette.parse(screenState.colorHex);

    return Screen(
      keyboardHandler: true,
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.c.screenGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              _FormHeader(
                title: screenState.isEdit ? 'Edit habit' : 'New habit',
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: ListView(
                  padding: Space.h.t20,
                  children: [
                    Space.y.t12,
                    _PreviewTile(
                      name: screenState.nameController.text,
                      emoji: screenState.emoji,
                      color: activeColor,
                    ),
                    Space.y.t20,
                    Text(
                      'NAME',
                      style: AppText.l1b
                          .cl(AppTheme.c.inkFaint)
                          .copyWith(letterSpacing: 1.2),
                    ),
                    Space.y.t08,
                    Container(
                      padding: Space.sym(16, 12),
                      decoration: BoxDecoration(
                        color: AppTheme.c.specBackground,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.c.fieldBorder,
                          width: 1.2,
                        ),
                      ),
                      child: TextField(
                        key: const ValueKey(_FormKeys.name),
                        controller: screenState.nameController,
                        maxLength: 100,
                        buildCounter: (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) =>
                            null,
                        style: AppText.b1b.cl(AppTheme.c.text),
                        decoration: InputDecoration(
                          hintText: 'e.g. Read 20 pages',
                          hintStyle: AppText.b1.cl(AppTheme.c.hint),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (_) => screenState.onNameChanged(),
                      ),
                    ),
                    Space.y.t20,
                    Text(
                      'ICON',
                      style: AppText.l1b
                          .cl(AppTheme.c.inkFaint)
                          .copyWith(letterSpacing: 1.2),
                    ),
                    Space.y.t08,
                    _EmojiPickerGrid(
                      selected: screenState.emoji,
                      emojis: _FormPresets.presetEmojis,
                      onSelected: screenState.setEmoji,
                    ),
                    Space.y.t20,
                    Text(
                      'COLOR',
                      style: AppText.l1b
                          .cl(AppTheme.c.inkFaint)
                          .copyWith(letterSpacing: 1.2),
                    ),
                    Space.y.t08,
                    _ColorPickerRow(
                      selectedHex: screenState.colorHex,
                      palette: HabitPalette.colors,
                      onSelected: screenState.setColorHex,
                    ),
                    if (screenState.isEdit) ...[
                      Space.y.t32,
                      Center(
                        child: TextButton(
                          onPressed: () => screenState.confirmDelete(context),
                          child: Text(
                            'Delete habit',
                            style: AppText.b1b.cl(AppTheme.c.error),
                          ),
                        ),
                      ),
                    ],
                    Space.y.t32,
                  ],
                ),
              ),
              Padding(
                padding: Space.sym(20, 16),
                child: AppButton(
                  label: screenState.isEdit ? 'Save changes' : 'Add habit',
                  style: .primary,
                  size: .large,
                  mainAxisSize: MainAxisSize.max,
                  state: screenState.canSubmit ? .def : .disabled,
                  onTap: screenState.canSubmit
                      ? () => screenState.submit(context)
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
