part of '../tasks.dart';

class _TasksShimmer extends StatelessWidget {
  const _TasksShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return SafeArea(
      child: Padding(
        padding: Space.h.t20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Space.y.t16,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppShimmer.rectangular(
                      width: 102,
                      height: 28,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    Space.y.t04,
                    AppShimmer.rectangular(
                      width: 140,
                      height: 14,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
                AppShimmer.circular(radius: 18),
              ],
            ),
            Space.y.t16,
            AppShimmer.rectangular(
              width: double.infinity,
              height: 48,
              borderRadius: BorderRadius.circular(14),
            ),
            Space.y.t20,
            AppShimmer.rectangular(
              width: 110,
              height: 14,
              borderRadius: BorderRadius.circular(4),
            ),
            Space.y.t08,
            AppShimmer.rectangular(
              width: double.infinity,
              height: 220,
              borderRadius: BorderRadius.circular(16),
            ),
          ],
        ),
      ),
    );
  }
}
