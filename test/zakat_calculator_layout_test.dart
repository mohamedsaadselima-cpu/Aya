import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/screens/fiqh/zakat_calculator_screen.dart';

/// The zakat calculator's rows did not fit the screen: at 320dp five rows ran
/// past the right edge by up to 276px, and at 360dp by up to 236px, in both
/// languages. A screen the reader scrolls only lays out the cards it reaches,
/// so the test walks the whole page and fails on the framework's overflow
/// error at any point rather than checking the first frame alone.
void main() {
  for (final width in <double>[320, 360]) {
    for (final english in <bool>[false, true]) {
      final language = english ? 'English' : 'Arabic';
      testWidgets('the zakat calculator lays out at ${width.toInt()}dp in $language',
          (tester) async {
        tester.view.physicalSize = Size(width * 3, 640 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        final overflows = <String>[];
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          final text = details.exceptionAsString();
          if (text.contains('overflowed')) overflows.add(text.split('\n').first);
        };
        addTearDown(() => FlutterError.onError = previous);

        await tester.pumpWidget(
          MaterialApp(home: ZakatCalculatorScreen(isEnglish: english)),
        );
        await tester.pump(const Duration(milliseconds: 200));

        // Walk to the end of the page so every section card is laid out.
        final scrollable = find.byType(Scrollable).first;
        for (var step = 0; step < 12; step++) {
          await tester.drag(scrollable, const Offset(0, -320));
          await tester.pump(const Duration(milliseconds: 50));
          tester.takeException();
        }

        expect(overflows, isEmpty,
            reason: 'a row ran past the ${width.toInt()}dp edge: $overflows');
      });
    }
  }
}
