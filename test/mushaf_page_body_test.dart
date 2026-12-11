import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/models/quran_models.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/utils/mushaf_lines.dart';
import 'package:aya_app/utils/mushaf_page_content.dart';
import 'package:aya_app/widgets/mushaf_page_body.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What one mushaf page costs, and what a scroll costs.
///
/// The reader screen cannot be pumped here (it holds timers and a database
/// handle), so the page was split into [buildMushafPageContent], which builds a
/// page's pieces, and [MushafPageBody], which paints them. Both are the code the
/// reader runs, measured with the app's faces and real ayah text from the seed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const List<List<Object>> ayahs = <List<Object>>[
    <Object>[1, "الٓمٓ"],
    <Object>[2, "ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدࣰى لِّلۡمُتَّقِينَ"],
    <Object>[3, "ٱلَّذِينَ يُؤۡمِنُونَ بِٱلۡغَيۡبِ وَيُقِيمُونَ ٱلصَّلَوٰةَ وَمِمَّا رَزَقۡنَٰهُمۡ يُنفِقُونَ"],
    <Object>[4, "وَٱلَّذِينَ يُؤۡمِنُونَ بِمَآ أُنزِلَ إِلَيۡكَ وَمَآ أُنزِلَ مِن قَبۡلِكَ وَبِٱلۡأٓخِرَةِ هُمۡ يُوقِنُونَ"],
    <Object>[5, "أُوْلَٰٓئِكَ عَلَىٰ هُدࣰى مِّن رَّبِّهِمۡۖ وَأُوْلَٰٓئِكَ هُمُ ٱلۡمُفۡلِحُونَ"],
    <Object>[6, "إِنَّ ٱلَّذِينَ كَفَرُواْ سَوَآءٌ عَلَيۡهِمۡ ءَأَنذَرۡتَهُمۡ أَمۡ لَمۡ تُنذِرۡهُمۡ لَا يُؤۡمِنُونَ"],
    <Object>[7, "خَتَمَ ٱللَّهُ عَلَىٰ قُلُوبِهِمۡ وَعَلَىٰ سَمۡعِهِمۡۖ وَعَلَىٰٓ أَبۡصَٰرِهِمۡ غِشَٰوَةࣱۖ وَلَهُمۡ عَذَابٌ عَظِيمࣱ"],
    <Object>[8, "وَمِنَ ٱلنَّاسِ مَن يَقُولُ ءَامَنَّا بِٱللَّهِ وَبِٱلۡيَوۡمِ ٱلۡأٓخِرِ وَمَا هُم بِمُؤۡمِنِينَ"],
    <Object>[9, "يُخَٰدِعُونَ ٱللَّهَ وَٱلَّذِينَ ءَامَنُواْ وَمَا يَخۡدَعُونَ إِلَّآ أَنفُسَهُمۡ وَمَا يَشۡعُرُونَ"],
    <Object>[10, "فِي قُلُوبِهِم مَّرَضࣱ فَزَادَهُمُ ٱللَّهُ مَرَضࣰاۖ وَلَهُمۡ عَذَابٌ أَلِيمُۢ بِمَا كَانُواْ يَكۡذِبُونَ"],
    <Object>[11, "وَإِذَا قِيلَ لَهُمۡ لَا تُفۡسِدُواْ فِي ٱلۡأَرۡضِ قَالُوٓاْ إِنَّمَا نَحۡنُ مُصۡلِحُونَ"],
    <Object>[12, "أَلَآ إِنَّهُمۡ هُمُ ٱلۡمُفۡسِدُونَ وَلَٰكِن لَّا يَشۡعُرُونَ"],
    <Object>[13, "وَإِذَا قِيلَ لَهُمۡ ءَامِنُواْ كَمَآ ءَامَنَ ٱلنَّاسُ قَالُوٓاْ أَنُؤۡمِنُ كَمَآ ءَامَنَ ٱلسُّفَهَآءُۗ أَلَآ إِنَّهُمۡ هُمُ ٱلسُّفَهَآءُ وَلَٰكِن لَّا يَعۡلَمُونَ"],
    <Object>[14, "وَإِذَا لَقُواْ ٱلَّذِينَ ءَامَنُواْ قَالُوٓاْ ءَامَنَّا وَإِذَا خَلَوۡاْ إِلَىٰ شَيَٰطِينِهِمۡ قَالُوٓاْ إِنَّا مَعَكُمۡ إِنَّمَا نَحۡنُ مُسۡتَهۡزِءُونَ"],
    <Object>[15, "ٱللَّهُ يَسۡتَهۡزِئُ بِهِمۡ وَيَمُدُّهُمۡ فِي طُغۡيَٰنِهِمۡ يَعۡمَهُونَ"],
    <Object>[16, "أُوْلَٰٓئِكَ ٱلَّذِينَ ٱشۡتَرَوُاْ ٱلضَّلَٰلَةَ بِٱلۡهُدَىٰ فَمَا رَبِحَت تِّجَٰرَتُهُمۡ وَمَا كَانُواْ مُهۡتَدِينَ"],
    <Object>[17, "مَثَلُهُمۡ كَمَثَلِ ٱلَّذِي ٱسۡتَوۡقَدَ نَارࣰا فَلَمَّآ أَضَآءَتۡ مَا حَوۡلَهُۥ ذَهَبَ ٱللَّهُ بِنُورِهِمۡ وَتَرَكَهُمۡ فِي ظُلُمَٰتࣲ لَّا يُبۡصِرُونَ"],
    <Object>[18, "صُمُّۢ بُكۡمٌ عُمۡيࣱ فَهُمۡ لَا يَرۡجِعُونَ"],
    <Object>[19, "أَوۡ كَصَيِّبࣲ مِّنَ ٱلسَّمَآءِ فِيهِ ظُلُمَٰتࣱ وَرَعۡدࣱ وَبَرۡقࣱ يَجۡعَلُونَ أَصَٰبِعَهُمۡ فِيٓ ءَاذَانِهِم مِّنَ ٱلصَّوَٰعِقِ حَذَرَ ٱلۡمَوۡتِۚ وَٱللَّهُ مُحِيطُۢ بِٱلۡكَٰفِرِينَ"],
    <Object>[20, "يَكَادُ ٱلۡبَرۡقُ يَخۡطَفُ أَبۡصَٰرَهُمۡۖ كُلَّمَآ أَضَآءَ لَهُم مَّشَوۡاْ فِيهِ وَإِذَآ أَظۡلَمَ عَلَيۡهِمۡ قَامُواْۚ وَلَوۡ شَآءَ ٱللَّهُ لَذَهَبَ بِسَمۡعِهِمۡ وَأَبۡصَٰرِهِمۡۚ إِنَّ ٱللَّهَ عَلَىٰ كُلِّ شَيۡءࣲ قَدِيرࣱ"],
    <Object>[21, "يَٰٓأَيُّهَا ٱلنَّاسُ ٱعۡبُدُواْ رَبَّكُمُ ٱلَّذِي خَلَقَكُمۡ وَٱلَّذِينَ مِن قَبۡلِكُمۡ لَعَلَّكُمۡ تَتَّقُونَ"],
    <Object>[22, "ٱلَّذِي جَعَلَ لَكُمُ ٱلۡأَرۡضَ فِرَٰشࣰا وَٱلسَّمَآءَ بِنَآءࣰ وَأَنزَلَ مِنَ ٱلسَّمَآءِ مَآءࣰ فَأَخۡرَجَ بِهِۦ مِنَ ٱلثَّمَرَٰتِ رِزۡقࣰا لَّكُمۡۖ فَلَا تَجۡعَلُواْ لِلَّهِ أَندَادࣰا وَأَنتُمۡ تَعۡلَمُونَ"],
    <Object>[23, "وَإِن كُنتُمۡ فِي رَيۡبࣲ مِّمَّا نَزَّلۡنَا عَلَىٰ عَبۡدِنَا فَأۡتُواْ بِسُورَةࣲ مِّن مِّثۡلِهِۦ وَٱدۡعُواْ شُهَدَآءَكُم مِّن دُونِ ٱللَّهِ إِن كُنتُمۡ صَٰدِقِينَ"],
    <Object>[24, "فَإِن لَّمۡ تَفۡعَلُواْ وَلَن تَفۡعَلُواْ فَٱتَّقُواْ ٱلنَّارَ ٱلَّتِي وَقُودُهَا ٱلنَّاسُ وَٱلۡحِجَارَةُۖ أُعِدَّتۡ لِلۡكَٰفِرِينَ"],
  ];

  Future<void> loadFaces() async {
    for (final List<String> face in <List<String>>[
      <String>['KFGQPC Hafs', 'assets/fonts/KFGQPC-Hafs-V30.ttf'],
      <String>['NotoNaskhArabic', 'assets/fonts/NotoNaskhArabic-Variable.ttf'],
    ]) {
      final File f = File(face[1]);
      expect(f.existsSync(), isTrue, reason: 'the face must ship: ${face[1]}');
      final FontLoader loader = FontLoader(face[0])
        ..addFont(Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(f.readAsBytesSync())),
        ));
      await loader.load();
    }
  }

  List<Ayah> chunk() => <Ayah>[
        for (final List<Object> a in ayahs)
          Ayah(
            number: a[0] as int,
            numberInSurah: a[0] as int,
            text: a[1] as String,
            translation: '',
            juz: 1,
            hizb: 1,
          ),
      ];

  TextStyle bodyStyle() => TextStyle(
        fontFamily: Aya.mushafFamily,
        fontFamilyFallback: Aya.mushafFallback,
        fontSize: 22 * Aya.mushafScale,
        height: Aya.mushafLineHeight,
        color: Aya.mushafInk,
      );

  MushafPageContent contentFor(BuildContext context, TextStyle body) =>
      buildMushafPageContent(
        chunk: chunk(),
        context: context,
        verseStyleOf: (Ayah a) => body,
        isMasked: (Ayah a) => false,
        tajweedEnabled: false,
        blurColor: Aya.mushafInk,
        recognizerFor: null,
      );

  testWidgets('one page builds once, and a scroll does not rebuild it',
      (WidgetTester tester) async {
    await loadFaces();
    ayaMode.value = AyaMode.dew;
    addTearDown(() => ayaMode.value = AyaMode.dark);
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    final BuildContext ctx = tester.element(find.byType(MaterialApp));

    final TextStyle body = bodyStyle();
    final StrutStyle strut = mushafStrut(body);
    final Stopwatch piecesWatch = Stopwatch()..start();
    final MushafPageContent content = contentFor(ctx, body);
    piecesWatch.stop();
    print('pieces: ${content.pieces.length} pieces, '
        '${content.stylePerChar.length} styles, '
        '${piecesWatch.elapsedMicroseconds} us');

    MushafChunkLines buildPage() => buildMushafLines(
          pieces: content.pieces,
          body: body,
          mark: content.markStyle,
          width: 328,
          justifyLast: true,
          textScaler: TextScaler.noScaling,
          strut: strut,
        );

    final int b0 = mushafLineBuilds;
    final int l0 = mushafPainterLayouts;
    final Stopwatch watch = Stopwatch()..start();
    final MushafChunkLines page = buildPage();
    watch.stop();
    print('page build: ${page.lines.length} lines, '
        '${mushafLineBuilds - b0} builder call(s), '
        '${mushafPainterLayouts - l0} TextPainter layouts, '
        '${watch.elapsedMilliseconds} ms');

    final Map<int, MushafChunkLines> cache = <int, MushafChunkLines>{};
    MushafChunkLines linesFor(int index) => cache[index] ??= buildPage();

    await tester.binding.setSurfaceSize(const Size(360, 780));
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView.builder(
          itemCount: 20,
          itemBuilder: (BuildContext context, int index) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: MushafPageBody(
              lines: linesFor(index).lines,
              stylePerChar: content.stylePerChar,
              recognizers: const <GestureRecognizer>[],
              strut: strut,
              textScaler: TextScaler.noScaling,
            ),
          ),
        ),
      ),
    ));
    await tester.pump();

    final int b1 = mushafLineBuilds;
    final int l1 = mushafPainterLayouts;
    print('first frame: ${mushafLineBuilds - b0} builder calls, '
        '${mushafPainterLayouts - l0} TextPainter layouts, '
        'RichText on screen: ${find.byType(RichText).evaluate().length}');

    for (int i = 0; i < 60; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -20),
          warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 16));
    }
    print('60 scroll frames: ${mushafLineBuilds - b1} builder calls, '
        '${mushafPainterLayouts - l1} TextPainter layouts');
    expect(mushafLineBuilds - b1, lessThanOrEqualTo(1),
        reason: 'the builder ran more than once for the page that entered');
    await tester.binding.setSurfaceSize(null);
  });

  /// What a prefetch buys, measured on the reader's own path.
  ///
  /// The same list is pumped twice: with the page's lines already built, which
  /// is what a prefetch leaves in the cache, and with the cache cold, which is
  /// what the reader used to pay when a page scrolled into view.
  testWidgets('a prefetched page costs the frame far less than a cold one',
      (WidgetTester tester) async {
    await loadFaces();
    ayaMode.value = AyaMode.dew;
    addTearDown(() => ayaMode.value = AyaMode.dark);
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    final BuildContext ctx = tester.element(find.byType(MaterialApp));

    final TextStyle body = bodyStyle();
    final StrutStyle strut = mushafStrut(body);
    final MushafPageContent content = contentFor(ctx, body);
    MushafChunkLines buildPage() => buildMushafLines(
          pieces: content.pieces,
          body: body,
          mark: content.markStyle,
          width: 328,
          justifyLast: true,
          textScaler: TextScaler.noScaling,
          strut: strut,
        );

    Future<int> firstFrameWith({required bool warm}) async {
      final Map<int, MushafChunkLines> cache = <int, MushafChunkLines>{};
      if (warm) {
        cache[0] = buildPage();
        cache[1] = buildPage();
      }
      await tester.binding.setSurfaceSize(const Size(360, 780));
      final Stopwatch watch = Stopwatch()..start();
      await tester.pumpWidget(MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: ListView.builder(
            itemCount: 20,
            itemBuilder: (BuildContext context, int index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: MushafPageBody(
                lines: (cache[index] ??= buildPage()).lines,
                stylePerChar: content.stylePerChar,
                recognizers: const <GestureRecognizer>[],
                strut: strut,
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
        ),
      ));
      watch.stop();
      return watch.elapsedMilliseconds;
    }

    final int cold = await firstFrameWith(warm: false);
    final int warm = await firstFrameWith(warm: true);
    print('first frame: lines built on the frame $cold ms, '
        'lines already built $warm ms');
    expect(warm, lessThan(cold),
        reason: 'a prefetched page should cost the frame less than a cold one');
    await tester.binding.setSurfaceSize(null);
  });
}
