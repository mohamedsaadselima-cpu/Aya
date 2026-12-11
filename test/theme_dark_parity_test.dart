import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/theme/aya_design.dart';

/// The night palette is what every shipped build paints. Changing the day
/// palette must not move a single night pixel, so every night value is pinned
/// here to the literal it had before «ندى بارد» landed.
void main() {
  tearDown(() => ayaMode.value = AyaMode.dark);

  test('the night palette is byte-identical to the shipped one', () {
    ayaMode.value = AyaMode.dark;

    const Map<String, Color> expected = <String, Color>{
      'ground': Color(0xFF04150F),
      'groundDeep': Color(0xFF020F0A),
      'groundGlow': Color(0xFF1F5F46),
      'panelTop': Color(0xFF072019),
      'panelBottom': Color(0xFF0A2A20),
      'cardFill': Color(0x09FFFFFF),
      'hairline': Color(0x29E3C08A),
      'bandFill': Color(0x1AE3C08A),
      'gold': Color(0xFFE3C08A),
      'goldLight': Color(0xFFF8E6C2),
      'goldMid': Color(0xFFC9A25F),
      'goldDim': Color(0xFF8A6C3C),
      'textPrimary': Color(0xFFF1EBDD),
      'textSecondary': Color(0xFF8CA396),
      'textTertiary': Color(0xFF7F9187),
      'danger': Color(0xFFC47871),
      'sourceText': Color(0xFFE4DCC7),
      'sourceFill': Color(0x14E3C08A),
      'sourceBorder': Color(0x59E3C08A),
      'skyline': Color(0xF2071A12),
      'primary': Color(0xFFE3C08A),
      'onPrimary': Color(0xFF04150F),
      'mushafInk': Color(0xFFF1EBDD),
      'readingPage': Color(0xFF020F0A),
      'readingInk': Color(0xFFF1EBDD),
      'readingInk2': Color(0xFFA9B8AD),
      'readingRule': Color(0x1FE3C08A),
      'readingQuote': Color(0x0FE3C08A),
      'sliderOverlay': Color(0x22E3C08A),
      'selection': Color(0x33E3C08A),
      'mediaNotificationAccent': Color(0xFFE5C158),
      'lockscreenAdhanGold': Color(0xFFE3C08A),
    };

    final Map<String, Color> actual = <String, Color>{
      'ground': Aya.ground,
      'groundDeep': Aya.groundDeep,
      'groundGlow': Aya.groundGlow,
      'panelTop': Aya.panelTop,
      'panelBottom': Aya.panelBottom,
      'cardFill': Aya.cardFill,
      'hairline': Aya.hairline,
      'bandFill': Aya.bandFill,
      'gold': Aya.gold,
      'goldLight': Aya.goldLight,
      'goldMid': Aya.goldMid,
      'goldDim': Aya.goldDim,
      'textPrimary': Aya.textPrimary,
      'textSecondary': Aya.textSecondary,
      'textTertiary': Aya.textTertiary,
      'danger': Aya.danger,
      'sourceText': Aya.sourceText,
      'sourceFill': Aya.sourceFill,
      'sourceBorder': Aya.sourceBorder,
      'skyline': Aya.skyline,
      'primary': Aya.primary,
      'onPrimary': Aya.onPrimary,
      'mushafInk': Aya.mushafInk,
      'readingPage': Aya.readingPage,
      'readingInk': Aya.readingInk,
      'readingInk2': Aya.readingInk2,
      'readingRule': Aya.readingRule,
      'readingQuote': Aya.readingQuote,
      'sliderOverlay': Aya.sliderOverlay,
      'selection': Aya.selection,
      'mediaNotificationAccent': Aya.mediaNotificationAccent,
      'lockscreenAdhanGold': Aya.lockscreenAdhanGold,
    };

    expect(actual, expected);
  });

  test('the night gradients are unchanged', () {
    ayaMode.value = AyaMode.dark;
    expect(Aya.numberGradient.colors, const <Color>[
      Color(0xFFFBEFD3),
      Color(0xFFEFD4A2),
      Color(0xFFD9B478),
      Color(0xFFB98F49),
    ]);
    expect(Aya.topGlow.colors, const <Color>[
      Color(0x8C1F5F46),
      Color(0x001F5F46),
    ]);
    expect(Aya.bottomGlow.colors, const <Color>[
      Color(0x1AE3C08A),
      Color(0x00E3C08A),
    ]);
  });

  test('the dew palette carries the measured B values', () {
    ayaMode.value = AyaMode.dew;
    expect(Aya.ground, const Color(0xFFEDF2EE));
    expect(Aya.gold, const Color(0xFF7B5C12));
    expect(Aya.goldLight, const Color(0xFFA8832F));
    expect(Aya.primary, const Color(0xFF0F5238));
    expect(Aya.onPrimary, const Color(0xFFFFFFFF));
    expect(Aya.textPrimary, const Color(0xFF0E2A1F));
    expect(Aya.textTertiary, const Color(0xFF576B61));
    expect(Aya.mushafInk, const Color(0xFF12281E));
    expect(Aya.readingPage, const Color(0xFFFBFCFA));
    expect(Aya.danger, const Color(0xFFA33F35));
    expect(Aya.mediaNotificationAccent, const Color(0xFF7B5C12));
  });
}
