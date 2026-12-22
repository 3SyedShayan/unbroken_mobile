part of '../form.dart';

class _NotesInput extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _NotesInput({
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final length = controller.text.length;
    final showCounter = length >= 4000;
    final isNearLimit = length >= 4800;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'DETAILS (OPTIONAL)',
              style: AppText.l1b
                  .cl(AppTheme.c.inkFaint)
                  .copyWith(letterSpacing: 1.2),
            ),
            if (showCounter)
              Text(
                '$length / ${Habit.maxNotesLength}',
                style: AppText.l1.cl(
                  isNearLimit ? AppTheme.c.warning : AppTheme.c.inkFaint,
                ),
              ),
          ],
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
            key: const ValueKey(_FormKeys.notes),
            controller: controller,
            minLines: 4,
            maxLines: 10,
            maxLength: Habit.maxNotesLength,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.sentences,
            buildCounter: (
              _, {
              required currentLength,
              required isFocused,
              maxLength,
            }) =>
                null,
            style: AppText.b1.cl(AppTheme.c.text).copyWith(height: 1.45),
            decoration: InputDecoration(
              hintText:
                  'Add your routine, rules, checklist, or why this habit matters…\n(Only visible when you open this habit)',
              hintStyle: AppText.b1.cl(AppTheme.c.hint).copyWith(height: 1.45),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
