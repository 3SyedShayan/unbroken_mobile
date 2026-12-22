import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unbroken_mobile/configs/configs.dart';
import 'package:unbroken_mobile/router/router.dart';
import 'package:unbroken_mobile/shared/widgets/feedback/app_snackbars.dart';

void main() {
  Widget buildTestApp() {
    return MaterialApp(
      scaffoldMessengerKey: scaffoldMessengerKey,
      builder: (context, child) {
        App.init(context);
        return child!;
      },
      home: const Scaffold(body: SizedBox.shrink()),
    );
  }

  group('SnackbarService duration & auto-dismissal', () {
    testWidgets('default duration is 2s and auto-dismisses', (tester) async {
      await tester.pumpWidget(buildTestApp());

      SnackbarService.instance.showInfo('Saved');
      await tester.pumpAndSettle();

      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.duration, const Duration(seconds: 2));
      expect(snackBar.persist, isFalse);
      expect(find.text('Saved'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.text('Saved'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('longer durations are clamped to 2s', (tester) async {
      await tester.pumpWidget(buildTestApp());

      SnackbarService.instance.showSuccess(
        'Done',
        duration: const Duration(seconds: 5),
      );
      await tester.pumpAndSettle();

      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.duration, const Duration(seconds: 2));
      expect(snackBar.persist, isFalse);
      expect(find.text('Done'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsNothing);
    });

    testWidgets('shorter durations are respected', (tester) async {
      await tester.pumpWidget(buildTestApp());

      SnackbarService.instance.showWarning(
        'Quick',
        duration: const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();

      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.duration, const Duration(seconds: 1));
      expect(snackBar.persist, isFalse);
      expect(find.text('Quick'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Quick'), findsNothing);
    });

    testWidgets('action snackbars auto-dismiss instead of persisting', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp());

      SnackbarService.instance.showInfo(
        'Deleted',
        title: null,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {},
        ),
      );
      await tester.pumpAndSettle();

      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snackBar.duration, const Duration(seconds: 2));
      expect(snackBar.persist, isFalse);
      expect(find.text('Undo'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
    });
  });
}
