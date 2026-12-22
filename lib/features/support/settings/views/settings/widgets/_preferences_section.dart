part of '../settings.dart';

class _PreferencesSection extends StatelessWidget {
  final DaySettings settings;
  final String? docId;

  const _PreferencesSection({
    required this.settings,
    required this.docId,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PREFERENCES',
          style: AppText.l1b
              .cl(AppTheme.c.inkFaint)
              .copyWith(letterSpacing: 1.2),
        ),
        Space.y.t12,
        Container(
          decoration: BoxDecoration(
            color: AppTheme.c.specBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.c.border, width: 1),
          ),
          child: Column(
            children: [
              _ToggleTile(
                icon: Icons.volume_up_rounded,
                title: 'Streak sounds & haptics',
                subtitle: 'Play a little spark and vibration on check-in',
                value: settings.streakSounds,
                onChanged: (val) =>
                    SettingsCubit.c(context).toggleStreakSounds(val),
              ),
              Divider(height: 1, indent: 56, color: AppTheme.c.divider),
              _ToggleTile(
                icon: Icons.calendar_month_rounded,
                title: 'Week starts Monday',
                subtitle: 'Otherwise weeks start on Sunday',
                value: settings.weekStartMonday,
                onChanged: (val) => SettingsCubit.c(
                  context,
                ).toggleWeekStartMonday(val, docId),
              ),
              Divider(height: 1, indent: 56, color: AppTheme.c.divider),
              _ToggleTile(
                icon: Icons.vertical_align_bottom_rounded,
                title: 'Sink completed habits',
                subtitle:
                    'Move completed habits to the bottom so pending habits stay on top',
                value: settings.sinkCompletedHabits,
                onChanged: (val) =>
                    SettingsCubit.c(context).toggleSinkCompletedHabits(val),
              ),
              Divider(height: 1, indent: 56, color: AppTheme.c.divider),
              _UnfinishedTasksActionTile(
                action: settings.unfinishedTasksAction,
                onChanged: (action) => SettingsCubit.c(
                  context,
                ).setUnfinishedTasksAction(action),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Padding(
      padding: Space.sym(16, 12),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppTheme.c.accent),
          Space.x.t16,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.b1b.cl(AppTheme.c.text)),
                Space.y.t04,
                Text(subtitle, style: AppText.b2.cl(AppTheme.c.subText)),
              ],
            ),
          ),
          Space.x.t12,
          Switch.adaptive(
            value: value,
            activeTrackColor: AppTheme.c.accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _UnfinishedTasksActionTile extends StatelessWidget {
  final UnfinishedTasksAction action;
  final ValueChanged<UnfinishedTasksAction> onChanged;

  const _UnfinishedTasksActionTile({
    required this.action,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Padding(
      padding: Space.sym(16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.replay_rounded, size: 22, color: AppTheme.c.accent),
              Space.x.t16,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Unfinished daily tasks',
                      style: AppText.b1b.cl(AppTheme.c.text),
                    ),
                    Space.y.t04,
                    Text(
                      action.description,
                      style: AppText.b2.cl(AppTheme.c.subText),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Space.y.t12,
          Container(
            padding: Space.sym(3, 3),
            decoration: BoxDecoration(
              color: AppTheme.c.subBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.c.border, width: 1),
            ),
            child: Row(
              children: [
                for (final option in UnfinishedTasksAction.values)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => onChanged(option),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: AppProps.fast,
                        curve: Curves.easeOutCubic,
                        padding: Space.sym(8, 6),
                        decoration: BoxDecoration(
                          color: action == option
                              ? AppTheme.c.specBackground
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          option.label,
                          textAlign: TextAlign.center,
                          style: AppText.l1b.cl(
                            action == option
                                ? AppTheme.c.accent
                                : AppTheme.c.subText,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
