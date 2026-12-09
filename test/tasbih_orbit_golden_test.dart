// The orbit draws one bead per repetition and lights them as the count passes,
// so it has to stay readable at every goal the app offers: 33 for the usual
// tasbih, 99 and 100 for the longer ones. A fixed twelve beads read as progress
// and were not progress at all, which is what this replaces.
//
// The counter inside the ring is rendered too, with the app's own fonts loaded.
// An empty circle judged the ring and nothing else, and the number is the part
// a person reads: a clipped digit, a gradient that paints the glyph invisible,
// or a goal line that overflows would all have passed a golden of an empty
// ring.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/theme/aya_theme.dart';
import 'package:aya_app/widgets/aya_tasbih_counter.dart';
import 'package:aya_app/widgets/aya_tasbih_orbit.dart';

/// The families the counter draws with: the count and its goal line are both
/// `sans`, which is NotoSansArabic. The others are loaded too, so a fallback
/// for an Arabic mark in the goal line still finds a real face instead of the
/// test harness's box-drawing placeholder.
Future<void> _loadFonts() async {
  const families = <String, List<String>>{
    'NotoSansArabic': <String>['assets/fonts/NotoSansArabic-Variable.ttf'],
    'NotoKufiArabic': <String>['assets/fonts/NotoKufiArabic-Variable.ttf'],
    'NotoNaskhArabic': <String>['assets/fonts/NotoNaskhArabic-Variable.ttf'],
    'ScheherazadeNew': <String>[
      'assets/fonts/ScheherazadeNew-Regular.ttf',
      'assets/fonts/ScheherazadeNew-Bold.ttf',
    ],
    'Scheherazade New': <String>[
      'assets/fonts/ScheherazadeNew-Regular.ttf',
      'assets/fonts/ScheherazadeNew-Bold.ttf',
    ],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      loader.addFont(rootBundle.load(path));
    }
    await loader.load();
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required int count,
  required int goal,
  required String golden,
}) async {
  await _loadFonts();
  await tester.binding.setSurfaceSize(const Size(340, 340));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAyaTheme(),
      home: Scaffold(
        backgroundColor: buildAyaTheme().scaffoldBackgroundColor,
        body: Center(
          child: AyaTasbihOrbit(
            size: 300,
            count: count,
            goal: goal,
            center: AyaTasbihCounter(count: count, goal: goal),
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
