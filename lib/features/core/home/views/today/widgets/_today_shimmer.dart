part of '../today.dart';

class _TodayShimmer extends StatelessWidget {
  const _TodayShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    App.init(context);
    return SafeArea(
      child: ListView(
        padding: Space.h.t20,
        children: [
          Space.y.t16,
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppShimmer.rectangular(
                    width: 84,
                    height: 14,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  Space.y.t04,
                  AppShimmer.rectangular(
                    width: 190,
                    height: 28,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
              const Spacer(),
              AppShimmer.circular(radius: 18),
            ],
          ),
          Space.y.t16,
          AppShimmer.rectangular(
            width: double.infinity,
            height: 74,
            borderRadius: BorderRadius.circular(16),
          ),
          Space.y.t16,
          AppShimmer.rectangular(
            width: double.infinity,
            height: 180,
            borderRadius: BorderRadius.circular(16),
          ),
          Space.y.t20,
          for (var i = 0; i < 3; i++) ...[
            AppShimmer.rectangular(
              width: double.infinity,
              height: 68,
              borderRadius: BorderRadius.circular(16),
            ),
            Space.y.t12,
          ],
        ],
      ),
    );
  }
}
