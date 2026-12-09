// The orbit draws one bead per repetition and lights them as the count passes,
// so it has to stay readable at every goal the app offers: 33 for the usual
// tasbih, 99 and 100 for the longer ones. A fixed twelve beads read as progress
// and were not progress at all, which is what this replaces.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/theme/aya_theme.dart';
import 'package:aya_app/widgets/aya_tasbih_orbit.dart';

Future<void> _pump(
  WidgetTester tester, {
  required int count,
  required int goal,
  required String golden,
}) async {
  await tester.binding.setSurfaceSize(const Size(340, 340));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAyaTheme(),
      home: Scaffold(
        backgroundColor: const Color(0xFF0B0F0D),
        body: Center(
          child: AyaTasbihOrbit(
            size: 300,
            count: count,
            goal: goal,
            // Empty: this golden judges the ring, and the count text needs the
            // app's fonts, which this harness does not load.
            center: const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await expectLater(find.byType(Scaffold), matchesGoldenFile(golden));
}

void main() {
  testWidgets('orbit at goal 33, a third of the way', (tester) async {
    await _pump(tester, count: 11, goal: 33, golden: 'goldens/tasbih_orbit_33.png');
  });

  testWidgets('orbit at goal 99, two thirds of the way', (tester) async {
    await _pump(tester, count: 66, goal: 99, golden: 'goldens/tasbih_orbit_99.png');
  });

  testWidgets('orbit at goal 100, complete', (tester) async {
    await _pump(tester, count: 100, goal: 100, golden: 'goldens/tasbih_orbit_100.png');
  });
}
