import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/features/core/goals/domain/goal_cadence.dart';
import 'package:unbroken_mobile/features/core/goals/models/goal_folder.dart';
import 'package:unbroken_mobile/features/core/goals/viewmodel/cubit.dart';
import 'package:unbroken_mobile/shared/widgets/core/buttons/button.dart';
import 'package:unbroken_mobile/shared/widgets/core/screen/screen.dart';

part '_state.dart';
part 'static/_form_keys.dart';
part 'widgets/_cadence_selector.dart';
part 'widgets/_color_picker.dart';
part 'widgets/_emoji_picker.dart';
part 'widgets/_form_header.dart';
part 'widgets/_preview_tile.dart';

class FolderFormScreen extends StatelessWidget {
  final GoalFolder? folder;

  const FolderFormScreen({super.key, this.folder});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return ChangeNotifierProvider<_ScreenState>(
      create: (_) => _ScreenState(folder: folder),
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
                title: screenState.isEdit ? 'Edit Folder' : 'New Goal Folder',
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: ListView(
                  padding: Space.h.t20,
                  children: [
                    Space.y.t12,
                    _PreviewTile(
                      name: screenState.nameController.text.isEmpty
                          ? screenState.cadence.label
                          : screenState.nameController.text,
                      emoji: screenState.emoji,
                      cadence: screenState.cadence,
                      color: activeColor,
                    ),
                    Space.y.t20,
                    Text(
                      'CADENCE',
                      style: AppText.l1b
                          .cl(AppTheme.c.subText)
                          .copyWith(letterSpacing: 1.2),
                    ),
                    Space.y.t08,
                    _CadenceSelector(
                      selected: screenState.cadence,
                      onSelected: screenState.onCadenceSelected,
                    ),
                    Space.y.t20,
                    Text(
                      'FOLDER NAME',
                      style: AppText.l1b
                          .cl(AppTheme.c.subText)
                          .copyWith(letterSpacing: 1.2),
                    ),
                    Space.y.t08,
                    Container(
                      padding: Space.sym(16, 12),
                      decoration: BoxDecoration(
                        color: AppTheme.c.specBackground,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.c.border,
                          width: 1.2,
                        ),
                      ),
                      child: TextField(
                        key: const ValueKey(_FormKeys.name),
                        controller: screenState.nameController,
                        style: AppText.b1b.cl(AppTheme.c.text),
                        decoration: InputDecoration(
                          hintText:
                              'e.g. This Week, November Goals, Weekend Sprint',
                          hintStyle: AppText.b1.cl(AppTheme.c.subText),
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
                          .cl(AppTheme.c.subText)
                          .copyWith(letterSpacing: 1.2),
                    ),
                    Space.y.t08,
                    _EmojiPicker(
                      selected: screenState.emoji,
                      emojis: _FormPresets.presetEmojis,
                      onSelected: screenState.setEmoji,
                    ),
                    Space.y.t20,
                    Text(
                      'ACCENT COLOR',
                      style: AppText.l1b
                          .cl(AppTheme.c.subText)
                          .copyWith(letterSpacing: 1.2),
                    ),
                    Space.y.t08,
                    _ColorPicker(
                      selected: screenState.colorHex,
                      palette: HabitPalette.colors,
                      onSelected: screenState.setColorHex,
                    ),
                    Space.y.t32,
                    AppButton(
                      label: screenState.isEdit
                          ? 'Save Changes'
                          : 'Create Folder',
                      style: .primary,
                      size: .large,
                      onTap: () => screenState.submit(context),
                    ),
                    if (screenState.isEdit) ...[
                      Space.y.t12,
                      AppButton(
                        label: 'Archive Folder',
                        style: .creamy,
                        size: .medium,
                        onTap: () => screenState.archive(context),
                      ),
                      Space.y.t12,
                      AppButton(
                        label: 'Delete Folder',
                        style: .error,
                        size: .medium,
                        onTap: () => screenState.confirmDelete(context),
                      ),
                    ],
                    Space.y.t32,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
