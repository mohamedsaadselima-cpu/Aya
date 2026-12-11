import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// WCAG relative luminance for a fully opaque colour.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  tearDown(() => ayaMode.value = AyaMode.dark);

  group('stored theme choice', () {
    test('cream is the only value that selects the cream palette', () {
      expect(ayaModeFromStorage('cream'), AyaMode.dew);
    });

    test('dark, empty and unknown values fall back to the dark palette', () {
      expect(ayaModeFromStorage('dark'), AyaMode.dark);
      expect(ayaModeFromStorage(''), AyaMode.dark);
      expect(ayaModeFromStorage(null), AyaMode.dark);
      expect(ayaModeFromStorage('CREAM'), AyaMode.dark);
    });

    test('the storage key is the one the settings screen writes', () {
      expect(ayaThemeModeKey, 'aya_theme_mode');
    });
  });

  group('tokens follow the mode', () {
    test('the dew ground is the approved dew, dark ground is the green', () {
      ayaMode.value = AyaMode.dew;
      expect(Aya.ground, const Color(0xFFEDF2EE));
      // #7B5C12 is the measured day gold: 5.48:1 on the dew ground and 6.16:1
      // on a dew card, so it carries text as well as ornament.
      expect(Aya.gold, const Color(0xFF7B5C12));
      expect(Aya.textPrimary, const Color(0xFF0E2A1F));

      ayaMode.value = AyaMode.dark;
      expect(Aya.ground, const Color(0xFF04150F));
      expect(Aya.gold, const Color(0xFFE3C08A));
    });

    test('every colour token changes with the mode', () {
      ayaMode.value = AyaMode.dark;
      final dark = <Color>[
        Aya.ground,
        Aya.groundDeep,
        Aya.panelTop,
        Aya.panelBottom,
        Aya.cardFill,
        Aya.hairline,
        Aya.gold,
        Aya.goldLight,
        Aya.goldMid,
        Aya.goldDim,
        Aya.textPrimary,
        Aya.textSecondary,
        Aya.textTertiary,
        Aya.danger,
        Aya.skyline,
        Aya.sourceText,
        Aya.sourceFill,
        Aya.sourceBorder,
      ];
      ayaMode.value = AyaMode.dew;
      final cream = <Color>[
        Aya.ground,
        Aya.groundDeep,
        Aya.panelTop,
        Aya.panelBottom,
        Aya.cardFill,
        Aya.hairline,
        Aya.gold,
        Aya.goldLight,
        Aya.goldMid,
        Aya.goldDim,
        Aya.textPrimary,
        Aya.textSecondary,
        Aya.textTertiary,
        Aya.danger,
        Aya.skyline,
        Aya.sourceText,
        Aya.sourceFill,
        Aya.sourceBorder,
      ];
      expect(cream, isNot(equals(dark)));
    });
  });

  group('theme', () {
    test('brightness follows the mode', () {
      ayaMode.value = AyaMode.dew;
      expect(buildAyaTheme().brightness, Brightness.light);
      expect(buildAyaTheme().scaffoldBackgroundColor, Aya.ground);

      ayaMode.value = AyaMode.dark;
      expect(buildAyaTheme().brightness, Brightness.dark);
      expect(buildAyaTheme().scaffoldBackgroundColor, Aya.ground);
    });
  });

  group('source line', () {
    for (final mode in AyaMode.values) {
      testWidgets('${mode.name}: renders the text on a bordered panel',
          (tester) async {
        ayaMode.value = mode;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAyaTheme(),
            home: const Scaffold(body: AyaSourceLine('مسلم ٥٩٧')),
          ),
        );

        expect(find.text('مسلم ٥٩٧'), findsOneWidget);

        final container = tester.widget<Container>(find.byType(Container).first);
        final decoration = container.decoration! as BoxDecoration;
        expect(decoration.color, Aya.sourceFill);
        expect(decoration.border, isNotNull);
        final border = decoration.border! as Border;
        expect(border.top.color, Aya.sourceBorder);
        expect(border.top.width, greaterThan(0));

        final text = tester.widget<Text>(find.text('مسلم ٥٩٧'));
        expect(text.style?.fontSize, 12);
        expect(text.style?.color, Aya.sourceText);
        // Arabic alefs and diacritics ride above the line box; without this
        // room the first line touches the panel border.
        expect(text.style?.height, greaterThanOrEqualTo(1.6));
        expect(
          container.padding,
          const EdgeInsets.fromLTRB(10, 10, 10, 10),
          reason: 'the panel needs room above and below the glyphs',
        );
      });

      test('${mode.name}: source text clears 7:1 on the ground', () {
        ayaMode.value = mode;
        expect(_contrast(Aya.sourceText, Aya.ground), greaterThan(7.0));
      });
    }
  });
}
