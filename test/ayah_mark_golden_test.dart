// The end-of-ayah mark is U+06DD, a concatenation mark: the King Fahd face
// closes its rosette around the digits that follow it through a calt rule, and
// only when the mark and the digits sit in one run of that one face. This
// golden draws that run at the two sizes the app uses, with a one, two and
// three digit number, so a regression shows up as a picture rather than as a
// string comparison that would pass while the ornament came out empty.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/theme/aya_theme.dart';
import 'package:aya_app/widgets/aya_scripture_text.dart';

Future<void> _loadFonts() async {
  const families = <String, List<String>>{
    'KFGQPC Hafs': <String>['assets/fonts/KFGQPC-Hafs-V30.ttf'],
    'NotoSansArabic': <String>['assets/fonts/NotoSansArabic-Variable.ttf'],
    'NotoNaskhArabic': <String>['assets/fonts/NotoNaskhArabic-Variable.ttf'],
    'ScheherazadeNew': <String>[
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

void main() {
  testWidgets('the ayah mark closes around one, two and three digits',
      (tester) async {
    await _loadFonts();
    await tester.binding.setSurfaceSize(const Size(420, 460));
    const body = 'إِنَّ ٱللَّهَ مَعَ ٱلصَّٰبِرِينَ \u06DD';
    const numbers = <int>[7, 33, 255];
    const sizes = <double>[20, 22];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: Scaffold(
          backgroundColor: buildAyaTheme().scaffoldBackgroundColor,
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final size in sizes)
                    for (final n in numbers)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: AyaScriptureText(
                          text: body,
                          numbers: <int?>[n],
                          style: TextStyle(
                            fontSize: size,
                            height: 1.8,
                            fontWeight: FontWeight.bold,
                            color: Aya.gold,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/ayah_mark_kfgqpc.png'),
    );
  });
}
