import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/utils/text_helpers.dart';

/// The reader's text at the width a phone actually gives it.
///
/// Nothing in the suite rendered the reader before, so a change to the face,
/// the size, the marker or the line height could move where Flutter breaks a
/// line and no test would say so. This golden is that tripwire: it paints the
/// reader's own span shape (ayah text plus the ayah-end marker at its 1.15
/// size) at 390 wide, in the day palette, and any reflow shows up as a diff.
///
/// It is a golden of the text pipeline, not of the whole screen: the reader
/// screen itself cannot be pumped in this environment (it holds timers and a
/// database handle and never settles under the test clock).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // The face the reader actually draws with. Without it the golden paints
    // boxes, which is exactly the failure this test exists to catch.
    for (final List<String> face in <List<String>>[
      <String>['KFGQPC Hafs', 'assets/fonts/KFGQPC-Hafs-V30.ttf'],
      <String>['NotoNaskhArabic', 'assets/fonts/NotoNaskhArabic-Variable.ttf'],
    ]) {
      final Uint8List bytes = File(face[1]).readAsBytesSync();
      await (FontLoader(face[0])
            ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer))))
          .load();
    }
  });

  testWidgets('the reader text breaks the same way at 390 wide',
      (WidgetTester tester) async {
    ayaMode.value = AyaMode.dew;
    addTearDown(() => ayaMode.value = AyaMode.dark);

    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(780, 1400);
    addTearDown(tester.view.reset);

    // The same three ayahs the reading-position tests use, so the sample is
    // already in the repository and nobody retyped a verse for this file.
    const List<List<Object>> ayahs = <List<Object>>[
      <Object>[
        1,
        'وَإِذۡ أَخَذَ ٱللَّهُ مِيثَٰقَ ٱلنَّبِيِّـۧنَ لَمَآ ءَاتَيۡتُكُم مِّن كِتَٰبࣲ ',
      ],
      <Object>[2, 'وَحِكۡمَةࣲ ثُمَّ جَآءَكُمۡ رَسُولࣱ مُّصَدِّقࣱ لِّمَا مَعَكُمۡ '],
      <Object>[3, 'لَتُؤۡمِنُنَّ بِهِۦ وَلَتَنصُرُنَّهُۥ قَالَ أَءۡقَرۡرۡتُمۡ '],
    ];

    final TextStyle base = Aya.ayahStyle(22, color: Aya.mushafInk);
    final List<InlineSpan> spans = <InlineSpan>[];
    for (final List<Object> ayah in ayahs) {
      spans.add(TextSpan(text: ayah[1] as String));
      spans.add(TextSpan(
        text: '\u00A0\u06DD${toArabicDigits(ayah[0])}',
        style: base.copyWith(
          fontSize: (base.fontSize ?? 22) * 1.15,
          color: Aya.goldMid,
          fontFamilyFallback: const <String>[],
          fontWeight: FontWeight.normal,
        ),
      ));
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            color: Aya.ground,
            padding: const EdgeInsets.all(16),
            alignment: Alignment.topCenter,
            child: RichText(
              textAlign: TextAlign.justify,
              text: TextSpan(style: base, children: spans),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await expectLater(
      find.byType(RichText).first,
      matchesGoldenFile('goldens/reader_390.png'),
    );
  });
}
