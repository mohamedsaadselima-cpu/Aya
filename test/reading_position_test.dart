import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/models/quran_models.dart';
import 'package:aya_app/utils/reading_position.dart';

/// The mushaf header must name the ayah the reader is actually on. It used to
/// come from whichever five-ayah chunk was mostly on screen, so it could lag by
/// five ayahs and showed the wrong page across a paper page boundary. These
/// tests pin the ayah-level resolution that replaced it.
void main() {
  group('chunk layout', () {
    test('each ayah starts where the previous one ends', () {
      final ChunkLayout layout =
          buildChunkLayout(<String>['آية أولى ', 'آية ثانية ', 'آية ثالثة ']);
      expect(layout.ayahStarts, <int>[0, 9, 19]);
      expect(layout.text, 'آية أولى آية ثانية آية ثالثة ');
    });

    test('the ayah at a y is the last one whose top is above it', () {
      final List<double> tops = <double>[0, 100, 240];
      expect(ayahIndexAtY(tops: tops, localY: -12), 0);
      expect(ayahIndexAtY(tops: tops, localY: 0), 0);
      expect(ayahIndexAtY(tops: tops, localY: 99.0), 0);
      expect(ayahIndexAtY(tops: tops, localY: 100), 1);
      expect(ayahIndexAtY(tops: tops, localY: 239), 1);
      expect(ayahIndexAtY(tops: tops, localY: 240), 2);
      expect(ayahIndexAtY(tops: tops, localY: 5000), 2);
    });

    test('an empty chunk resolves to nothing', () {
      expect(ayahIndexAtY(tops: const <double>[], localY: 10), isNull);
    });
  });

  testWidgets('a page boundary inside a chunk is resolved to its own ayah',
      (WidgetTester tester) async {
    // Three ayahs painted as one paragraph, the way the reader paints a chunk.
    // The first two are on page 10, the third crosses onto page 11: the header
    // must say 11 while the reader is on the third ayah, even though the chunk
    // started on page 10.
    final List<Ayah> ayahs = <Ayah>[
      Ayah(
        number: 1,
        numberInSurah: 1,
        text: 'وَإِذۡ أَخَذَ ٱللَّهُ مِيثَٰقَ ٱلنَّبِيِّـۧنَ لَمَآ ءَاتَيۡتُكُم مِّن كِتَٰبࣲ ',
        translation: '',
        juz: 3,
        hizb: 5,
        page: 10,
      ),
      Ayah(
        number: 2,
        numberInSurah: 2,
        text: 'وَحِكۡمَةࣲ ثُمَّ جَآءَكُمۡ رَسُولࣱ مُّصَدِّقࣱ لِّمَا مَعَكُمۡ ',
        translation: '',
        juz: 3,
        hizb: 5,
        page: 10,
      ),
      Ayah(
        number: 3,
        numberInSurah: 3,
        text: 'لَتُؤۡمِنُنَّ بِهِۦ وَلَتَنصُرُنَّهُۥ قَالَ أَءۡقَرۡرۡتُمۡ ',
        translation: '',
        juz: 4,
        hizb: 6,
        page: 11,
      ),
    ];

    final List<String> painted = ayahs
        .map((Ayah a) => '${a.text}\u00A0\u06DD${a.numberInSurah}')
        .toList();
    final ChunkLayout layout = buildChunkLayout(painted);
    const TextStyle style = TextStyle(fontSize: 22, height: 2.1);
    final GlobalKey chunkKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: <Widget>[
              const SizedBox(height: 120),
              Padding(
                key: chunkKey,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text.rich(
                    TextSpan(children: <InlineSpan>[
                      for (final String t in painted)
                        TextSpan(text: t, style: style),
                    ]),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.justify,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderBox box =
        chunkKey.currentContext!.findRenderObject()! as RenderBox;
    final List<double> tops = measureAyahTops(
      layout: layout,
      style: style,
      width: box.size.width - 40,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.justify,
    );

    expect(tops.length, 3);
    expect(tops[0], closeTo(0, 0.5));
    expect(tops[1] > tops[0], isTrue);
    expect(tops[2] > tops[1], isTrue);

    // Just above the third ayah's first line is still the second ayah; at it,
    // the third.
    expect(ayahIndexAtY(tops: tops, localY: tops[2] - 1), 1);
    expect(ayahIndexAtY(tops: tops, localY: tops[2] + 1), 2);
    expect(ayahs[ayahIndexAtY(tops: tops, localY: tops[2] + 1)!].page, 11);
    expect(ayahs[ayahIndexAtY(tops: tops, localY: tops[2] - 1)!].page, 10);
  });

  testWidgets('scrolling moves the reported ayah', (WidgetTester tester) async {
    final List<String> painted = <String>[
      'آية رقم واحد طويلة بما يكفي لتأخذ أكثر من سطر واحد في هذا العرض الضيق ',
      'آية رقم اثنين طويلة بما يكفي لتأخذ أكثر من سطر واحد في هذا العرض الضيق ',
      'آية رقم ثلاثة طويلة بما يكفي لتأخذ أكثر من سطر واحد في هذا العرض الضيق ',
    ];
    final ChunkLayout layout = buildChunkLayout(painted);
    const TextStyle style = TextStyle(fontSize: 20, height: 2.0);
    final GlobalKey chunkKey = GlobalKey();
    final ScrollController controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 300,
            child: ListView(
              controller: controller,
              children: <Widget>[
                Padding(
                  key: chunkKey,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text.rich(
                      TextSpan(children: <InlineSpan>[
                        for (final String t in painted)
                          TextSpan(text: t, style: style),
                      ]),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.justify,
                    ),
                  ),
                ),
                const SizedBox(height: 600),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final RenderBox box =
        chunkKey.currentContext!.findRenderObject()! as RenderBox;
    final List<double> tops = measureAyahTops(
      layout: layout,
      style: style,
      width: box.size.width - 40,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.justify,
    );

    // At rest the first ayah is at the reading line; after scrolling past the
    // second ayah's top, the second is.
    expect(ayahIndexAtY(tops: tops, localY: 1), 0);
    controller.jumpTo(tops[1] + 1);
    await tester.pumpAndSettle();
    final double scrolledTop = controller.offset;
    expect(
      ayahIndexAtY(tops: tops, localY: scrolledTop + 1),
      1,
    );
  });
}
