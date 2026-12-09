import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aya_app/data/fiqh_chapters_data.dart';
import 'package:aya_app/screens/fiqh/fiqh_screen.dart';
import 'package:aya_app/screens/fiqh/salah_coach_screen.dart';
import 'package:aya_app/screens/fiqh/wudu_teaching_screen.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The fiqh screen now opens on a third tab, and its bar fills the width with
/// three labels at 320dp, the narrowest width the app supports.
///
/// The app's own fonts are loaded here, because the test's default font draws
/// every glyph as a full-width box: measured with it, labels look far wider
/// than they are and every row looks like it overflows. These assertions are
/// meant to describe the app, so the app's face does the measuring.
Future<void> _loadFont(String family, String path) async {
  final loader = FontLoader(family);
  loader.addFont(
    Future<ByteData>.value(ByteData.sublistView(File(path).readAsBytesSync())),
  );
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;

  setUpAll(() async {
    await _loadFont('NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Variable.ttf');
    await _loadFont('NotoSansArabic', 'assets/fonts/NotoSansArabic-Variable.ttf');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    storage = await StorageService.getInstance();
  });

  String arabicDigits(int n) {
    const digits = '٠١٢٣٤٥٦٧٨٩';
    return n.toString().split('').map((d) => digits[int.parse(d)]).join();
  }

  final labelsAr = <String>[
    'تعلّم',
    'الأبواب (${arabicDigits(FiqhChaptersData.chapters.length)})',
    'الأدوات والدليل',
  ];
  const labelsEn = <String>['Learn', 'Chapters (2)', 'Tools & Guides'];
  const bodiesAr = <String>[
    'تعلّم الوضوء خطوة بخطوة',
    'ابحث في أبواب الفقه الميسر...',
    'أدوات فقهية تفاعلية',
  ];
  const bodiesEn = <String>[
    'Learn wudu step by step',
    'Search book chapters...',
    'Interactive Fiqh Tools',
  ];

  Future<List<String>> pumpScreen(
    WidgetTester tester, {
    double textScale = 1.0,
  }) async {
    final overflows = <String>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final text = details.exceptionAsString();
      if (text.contains('overflowed')) overflows.add(text.split('\n').first);
      previousOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousOnError);

    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: FiqhScreen(storage: storage),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return overflows;
  }

  for (final language in <String>['ar']) {
    final labels = language == 'ar' ? labelsAr : labelsEn;
    final bodies = language == 'ar' ? bodiesAr : bodiesEn;

    testWidgets('three tabs fill 320dp ($language)', (tester) async {
      final overflows = await pumpScreen(tester);
      expect(overflows, isEmpty, reason: 'opening the screen at 320dp');

      final bar = tester.widget<TabBar>(find.byType(TabBar));
      expect(bar.isScrollable, isFalse,
          reason: 'the bar fills the width, as it did before the third tab');
      expect(bar.tabs.length, 3);

      // The screen opens on the teaching tab, which is the point of putting it
      // first.
      expect(find.text(bodies[0]), findsOneWidget,
          reason: 'the screen opens on تعلّم');

      final slot = 320 / 3;
      for (var i = 0; i < 3; i++) {
        final label = find.descendant(
          of: find.byType(TabBar),
          matching: find.text(labels[i]),
        );
        expect(label, findsOneWidget, reason: 'tab ${i + 1} label is present');

        // Each label has to fit the share a fixed bar gives it, or it fades
        // instead of failing loudly.
        final paragraph = tester.renderObject<RenderParagraph>(label);
        final width = paragraph.getMaxIntrinsicWidth(double.infinity);
        expect(width, lessThanOrEqualTo(slot),
            reason: 'tab ${i + 1} label "${labels[i]}" measures '
                '${width.toStringAsFixed(1)}px against a ${slot.toStringAsFixed(1)}px share');

        overflows.clear();
        await tester.tap(label);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(overflows, isEmpty, reason: 'after switching to tab ${i + 1}');

        for (var j = 0; j < 3; j++) {
          expect(
            find.text(bodies[j]),
            j == i ? findsOneWidget : findsNothing,
            reason: 'tab ${i + 1} shows its own content and nothing else',
          );
        }
      }
    });

    for (final textScale in <double>[1.0, 1.3]) {
      testWidgets('chapter cards at 320dp ($language, text scale $textScale)',
          (tester) async {
        final overflows = await pumpScreen(
          tester,
          textScale: textScale,
        );

        await tester.tap(find.descendant(
          of: find.byType(TabBar),
          matching: find.text(labels[1]),
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // The header row is the one with the number badge, the category chip
        // and the read toggle; the footer row carries the pages, the reading
        // time and the read link. Walk the list so the cards are laid out.
        final list = find.byType(CustomScrollView);
        for (var step = 0; step < 8; step++) {
          await tester.drag(list, const Offset(0, -300));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          expect(overflows, isEmpty,
              reason: 'chapter cards must not overflow at 320dp, '
                  'text scale $textScale, scroll step $step');
        }

        // The fix must not have bought its room by dropping anything.
        expect(
          find.byIcon(Icons.radio_button_unchecked).evaluate().isNotEmpty ||
              find.byIcon(Icons.check_circle).evaluate().isNotEmpty,
          isTrue,
          reason: 'the read toggle is still on the cards',
        );
        expect(
          find.text(language == 'ar' ? 'قراءة الباب' : 'Read Chapter'),
          findsWidgets,
          reason: 'the read link is still on the cards',
        );
      });
    }

    // The chapters label carries a hand-written number. This keeps it tied to
    // the data, so a chapter added later cannot leave a stale count on screen.
    testWidgets('the chapters tab names the number of chapters ($language)',
        (tester) async {
      await pumpScreen(tester);

      final bar = tester.widget<TabBar>(find.byType(TabBar));
      final label = (bar.tabs[1] as Tab).text!;
      final match = RegExp(r'\(([^)]+)\)').firstMatch(label);
      expect(match, isNotNull, reason: 'the chapters label carries its count');

      final western = match!.group(1)!.split('').map((c) {
        final index = '٠١٢٣٤٥٦٧٨٩'.indexOf(c);
        return index >= 0 ? '$index' : c;
      }).join();

      expect(int.tryParse(western), FiqhChaptersData.chapters.length,
          reason: 'the label "$label" must name the number of chapters the '
              'data actually holds');
    });

    // Every card on the learn tab opens the walkthrough it names, and the
    // counter on that walkthrough is the length of that card's own list. At
    // 320dp the cards have to be scrolled to, which is also how a person on a
    // small phone reaches them.
    testWidgets('every تعلّم card opens its own walkthrough ($language)',
        (tester) async {
      // The coach takes the fiqh screen's language now: the tab passes its own
      // flag down, so an Arabic tab opens an Arabic coach and its step counter
      // uses Arabic-Indic digits.
      final isArabic = language == 'ar';
      final overflows = await pumpScreen(tester);

      String digits(String value) {
        if (!isArabic) return value;
        const western = '0123456789';
        const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
        final buffer = StringBuffer();
        for (final char in value.split('')) {
          final position = western.indexOf(char);
          buffer.write(position >= 0 ? arabicDigits[position] : char);
        }
        return buffer.toString();
      }

      const groups = ['janazah', 'istikhara', 'qiyam', 'nawafil', 'kusuf'];

      // The seven cards the tab shows: the wudu teaching card, the fard
      // walkthrough, and one per non-fard prayer the data holds.
      final coachCards = <(String, List<SalahStep>, String)>[
        (
          'fiqh-prayer-coach',
          AzkarData.salahSteps,
          isArabic ? 'كيفية الصلاة' : 'How to pray'
        ),
        for (final group in groups)
          (
            'fiqh-prayer-coach-$group',
            AzkarData.salahStepsIn(group),
            isArabic
                ? AzkarData.salahStepsIn(group).first.title
                : AzkarData.salahStepsIn(group).first.titleEn
          ),
      ];

      expect(coachCards.length, 6,
          reason: 'six of the seven cards open the coach');
      for (final (key, steps, _) in coachCards) {
        expect(steps, isNotEmpty, reason: '$key has its own steps');
      }

      Future<void> reveal(String key) async {
        final card = find.byKey(Key(key));
        await tester.dragUntilVisible(
          card,
          find.byType(ListView).first,
          const Offset(0, -160),
        );
        await tester.pumpAndSettle();
        expect(card, findsOneWidget, reason: '$key is on the tab');
      }

      // Card one: the wudu teaching screen, its own walkthrough.
      await reveal('fiqh-wudu-teaching');
      await tester.tap(find.byKey(const Key('fiqh-wudu-teaching')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(WuduTeachingScreen), findsOneWidget,
          reason: 'the wudu card opens the wudu walkthrough');
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Cards two to seven: the coach, on that card's own prayer.
      for (final (key, steps, title) in coachCards) {
        await reveal(key);
        await tester.tap(find.byKey(Key(key)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));

        expect(find.byType(SalahCoachScreen), findsOneWidget,
            reason: '$key opens the coach');
        expect(
            find.descendant(of: find.byType(AppBar), matching: find.text(title)),
            findsOneWidget,
            reason: '$key opens the walkthrough named "$title"');
        expect(find.text(digits('1 / ${steps.length}')), findsOneWidget,
            reason: '$key must count its own ${steps.length} steps');

        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      expect(overflows, isEmpty, reason: 'no card overflows at 320dp');
    });
  }
}
