import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/shared/widgets/design/charts/app_line_chart.dart';

void main() {
  group('AppLineChart', () {
    testWidgets('renders 7 points, 30 points, and empty points without errors',
        (tester) async {
      final sevenPoints = [
        for (var i = 0; i < 7; i++)
          AppLineChartPoint(
            value: (i * 15).toDouble(),
            xLabel: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i],
            markerCount: i == 3 ? 2 : 0,
          ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: AppLineChart(
                points: sevenPoints,
                lineColor: Colors.orange,
                averageValue: 55,
                showPointDots: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppLineChart), findsOneWidget);

      final thirtyPoints = [
        for (var i = 0; i < 30; i++)
          AppLineChartPoint(
            value: ((i * 7) % 101).toDouble(),
            xLabel: 'D$i',
            hasData: i.isEven,
          ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: AppLineChart(
                points: thirtyPoints,
                lineColor: Colors.green,
                showPointDots: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppLineChart), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppLineChart(
              points: [],
              lineColor: Colors.orange,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppLineChart), findsOneWidget);
    });

    testWidgets('supports tap selection, toggle off, and horizontal drag scrub',
        (tester) async {
      int? selected;
      final points = [
        for (var i = 0; i < 7; i++)
          AppLineChartPoint(
            value: (i * 15).toDouble(),
            xLabel: 'D$i',
          ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SizedBox(
                  width: 340,
                  child: AppLineChart(
                    points: points,
                    lineColor: Colors.orange,
                    selectedIndex: selected,
                    onSelectIndex: (idx) => setState(() => selected = idx),
                    showPointDots: true,
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final box = tester.getRect(find.byType(AppLineChart));
      // Tap near right end -> selects last point
      await tester.tapAt(Offset(box.right - 12, box.center.dy));
      await tester.pumpAndSettle();
      expect(selected, 6);

      // Tap same spot again -> clears selection
      await tester.tapAt(Offset(box.right - 12, box.center.dy));
      await tester.pumpAndSettle();
      expect(selected, isNull);

      // Drag from left to middle -> updates selected index
      await tester.dragFrom(
        Offset(box.left + 40, box.center.dy),
        const Offset(140, 0),
      );
      await tester.pumpAndSettle();
      expect(selected, isNotNull);
      expect(selected, greaterThan(0));
    });

    testWidgets('renders ongoing trailing point across 1, 2, 7, and 30 points',
        (tester) async {
      for (final count in [1, 2, 7, 30]) {
        final points = [
          for (var i = 0; i < count; i++)
            AppLineChartPoint(
              value: ((i * 17) % 101).toDouble(),
              xLabel: 'D$i',
              isOngoing: i == count - 1,
              markerCount: count == 7 && i == 6 ? 1 : 0,
            ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AppLineChart(
                  points: points,
                  lineColor: Colors.orange,
                  averageValue: 50,
                  showPointDots: count <= 7,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AppLineChart), findsOneWidget);
      }
    });
  });
}
