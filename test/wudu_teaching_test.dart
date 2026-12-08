import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/data/wudu_teaching_data.dart';
import 'package:aya_app/screens/fiqh/wudu_teaching_screen.dart';

/// The step cards put a numbered badge and a kind chip beside a long Arabic
/// title, which is the one row nobody has seen rendered on a small phone. The
/// screen is a ListView, so the cards below the fold are laid out only when
/// they are scrolled into view: the test walks the whole list at 320 logical
/// pixels, the narrowest width the app still supports, and fails on the
/// framework's overflow error at any point.
void main() {
  testWidgets('the wudu teaching screen lays out at 320 logical pixels',
      (tester) async {
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: WuduTeachingScreen(isEnglish: false)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final list = find.byType(ListView);
    expect(list, findsOneWidget);

    // The step cards are the ones with the badge-and-chip row, so the walk has
    // to reach them; a test that never lays one out proves nothing.
    final firstStep = WuduTeachingData.stage.stepCards.first.titleAr;
    var sawStepCard = false;

    for (var step = 0; step < 14; step++) {
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'the layout must not overflow at 320px, scroll step $step');
      if (find.text(firstStep).evaluate().isNotEmpty) sawStepCard = true;
    }

    expect(sawStepCard, isTrue,
        reason: 'the walk must have laid out at least the first step card');
  });
}
