part of '../goals.dart';

class _GoalsShimmer extends StatelessWidget {
  const _GoalsShimmer({super.key});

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
                AppShimmer.rectangular(
                  width: 110,
                  height: 32,
                  borderRadius: BorderRadius.circular(8),
                ),
                AppShimmer.rectangular(
                  width: 84,
                  height: 34,
                  borderRadius: BorderRadius.circular(12),
                ),
              ],
            ),
            Space.y.t20,
            AppShimmer.rectangular(
              width: double.infinity,
              height: 120,
              borderRadius: BorderRadius.circular(16),
            ),
            Space.y.t20,
            AppShimmer.rectangular(
              width: 100,
              height: 14,
              borderRadius: BorderRadius.circular(4),
            ),
            Space.y.t08,
            AppShimmer.rectangular(
              width: double.infinity,
              height: 62,
              borderRadius: BorderRadius.circular(16),
            ),
          ],
        ),
      ),
    );
  }
}
