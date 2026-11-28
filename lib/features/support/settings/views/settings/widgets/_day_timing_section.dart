part of '../settings.dart';

class _DayTimingSection extends StatelessWidget {
  final int dayEndHour;
  final int atRiskHours;
  final ValueChanged<int> onDayEndChanged;
  final ValueChanged<int> onAtRiskChanged;

  const _DayTimingSection({
    required this.dayEndHour,
    required this.atRiskHours,
    required this.onDayEndChanged,
    required this.onAtRiskChanged,
  });

  String _dayExplanation(int hour) {
    final h = hour % 12;
    final display = h == 0 ? 12 : h;
    final suffix = hour < 12 ? 'AM' : 'PM';
    final hourLabel = '$display:00 $suffix';
    return "A check-in after midnight still counts for the day before. With the day ending at $hourLabel, a 12:30 AM note counts toward yesterday — so a late night doesn't break your streak.";
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DAY TIMING',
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
              _DayEndHourTile(
                dayEndHour: dayEndHour,
                onChanged: onDayEndChanged,
              ),
              Divider(height: 1, indent: 56, color: AppTheme.c.divider),
              _AtRiskWindowTile(
                atRiskHours: atRiskHours,
                onChanged: onAtRiskChanged,
              ),
            ],
          ),
        ),
        Space.y.t08,
        Padding(
          padding: Space.h.t08,
          child: Text(
            _dayExplanation(dayEndHour),
            style: AppText.l1.cl(AppTheme.c.inkMuted),
          ),
        ),
      ],
    );
  }
}

class _DayEndHourTile extends StatelessWidget {
  final int dayEndHour;
  final ValueChanged<int> onChanged;

  const _DayEndHourTile({
    required this.dayEndHour,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Padding(
      padding: Space.sym(16, 10),
      child: Row(
        children: [
          Icon(Icons.nightlight_round, size: 22, color: AppTheme.c.accent),
          Space.x.t16,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Day ends at', style: AppText.b1b.cl(AppTheme.c.text)),
                Space.y.t04,
                Text(
                  'When one logical day rolls into the next',
                  style: AppText.b2.cl(AppTheme.c.subText),
                ),
              ],
            ),
          ),
          Space.x.t08,
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: (dayEndHour >= 0 && dayEndHour <= 6) ? dayEndHour : 3,
              dropdownColor: AppTheme.c.specBackground,
              borderRadius: BorderRadius.circular(12),
              style: AppText.b1b.cl(AppTheme.c.text),
              icon: Icon(
                Icons.keyboard_arrow_down,
                color: AppTheme.c.subText,
                size: 18,
              ),
              items: List.generate(7, (i) {
                final display = i == 0 ? 12 : i;
                final label = '$display:00 AM';
                return DropdownMenuItem<int>(
                  value: i,
                  child: Text(label, style: AppText.b1b.cl(AppTheme.c.text)),
                );
              }),
              onChanged: (val) {
                if (val != null) onChanged(val);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AtRiskWindowTile extends StatelessWidget {
  final int atRiskHours;
  final ValueChanged<int> onChanged;

  const _AtRiskWindowTile({
    required this.atRiskHours,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return Padding(
      padding: Space.sym(16, 10),
      child: Row(
        children: [
          Icon(
            Icons.hourglass_bottom_rounded,
            size: 22,
            color: AppTheme.c.accent,
          ),
          Space.x.t16,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('At-risk window', style: AppText.b1b.cl(AppTheme.c.text)),
                Space.y.t04,
                Text(
                  'How early warnings start before day ends',
                  style: AppText.b2.cl(AppTheme.c.subText),
                ),
              ],
            ),
          ),
          Space.x.t08,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  Icons.remove_circle_outline,
                  size: 20,
                  color: atRiskHours > 1 ? AppTheme.c.accent : AppTheme.c.hint,
                ),
                onPressed:
                    atRiskHours > 1 ? () => onChanged(atRiskHours - 1) : null,
              ),
              Space.x.t04,
              Text(
                '$atRiskHours ${atRiskHours == 1 ? "hour" : "hours"}',
                style: AppText.b1b.cl(AppTheme.c.text),
              ),
              Space.x.t04,
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  Icons.add_circle_outline,
                  size: 20,
                  color: atRiskHours < 8 ? AppTheme.c.accent : AppTheme.c.hint,
                ),
                onPressed:
                    atRiskHours < 8 ? () => onChanged(atRiskHours + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
