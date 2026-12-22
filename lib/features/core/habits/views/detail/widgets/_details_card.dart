part of '../detail.dart';

class _DetailsCard extends StatelessWidget {
  static const int _collapsedMaxLines = 6;

  final Habit habit;
  final VoidCallback onEdit;

  const _DetailsCard({
    required this.habit,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final notes = (habit.notes ?? '').trim();

    if (notes.isEmpty) {
      return _EmptyDetailsPrompt(
        accentColor: habit.color,
        onTap: onEdit,
      );
    }

    final screenState = _ScreenState.s(context, true);
    final isExpanded = screenState.isDetailsExpanded;
    final textStyle = AppText.b1.cl(AppTheme.c.text).copyWith(height: 1.5);

    return Container(
      width: double.infinity,
      padding: Space.a.t16,
      decoration: BoxDecoration(
        color: AppTheme.c.specBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.c.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'DETAILS',
                style: AppText.l1b
                    .cl(AppTheme.c.inkFaint)
                    .copyWith(letterSpacing: 1.2),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onEdit,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: Space.sym(4, 2),
                  child: Text(
                    'Edit',
                    style: AppText.l1b.cl(habit.color),
                  ),
                ),
              ),
            ],
          ),
          Space.y.t12,
          LayoutBuilder(
            builder: (context, constraints) {
              final painter = TextPainter(
                text: TextSpan(text: notes, style: textStyle),
                maxLines: _collapsedMaxLines,
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout(maxWidth: constraints.maxWidth);
              final exceedsLimit = painter.didExceedMaxLines;
              painter.dispose();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSize(
                    duration: AppProps.fast,
                    curve: Curves.easeInOut,
                    alignment: Alignment.topLeft,
                    child: (exceedsLimit && !isExpanded)
                        ? Text(
                            notes,
                            style: textStyle,
                            maxLines: _collapsedMaxLines,
                            overflow: TextOverflow.ellipsis,
                          )
                        : SelectableText(
                            notes,
                            style: textStyle,
                          ),
                  ),
                  if (exceedsLimit) ...[
                    Space.y.t08,
                    GestureDetector(
                      onTap: screenState.toggleDetailsExpanded,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: Space.v.t04,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isExpanded ? 'Show less' : 'Show more',
                              style: AppText.b2b.cl(habit.color),
                            ),
                            Space.xf(2),
                            Icon(
                              isExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: habit.color,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyDetailsPrompt extends StatelessWidget {
  final Color accentColor;
  final VoidCallback onTap;

  const _EmptyDetailsPrompt({
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    App.init(context);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: Space.sym(16, 14),
        decoration: BoxDecoration(
          color: AppTheme.c.specBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.c.border, width: 1),
        ),
        child: Row(
          children: [
            Icon(
              Icons.notes_rounded,
              size: 18,
              color: AppTheme.c.inkFaint,
            ),
            Space.x.t08,
            Expanded(
              child: Text(
                'Add details',
                style: AppText.b1.cl(AppTheme.c.subText),
              ),
            ),
            Icon(
              Icons.add_rounded,
              size: 18,
              color: accentColor,
            ),
          ],
        ),
      ),
    );
  }
}
