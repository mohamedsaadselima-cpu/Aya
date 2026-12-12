
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


/// The two palettes the app ships: the deep green ground it was built in, and
/// the cool dew one that sits beside it, picked in settings.
enum AyaMode { dark, dew }

/// The palette in use. Every colour token resolves through it, so a screen
/// that reads [Aya.gold] reads the gold of the palette the app is in and never
/// has to be told which one that is.
///
/// It is a notifier because the whole app repaints when it changes: the root
/// widget listens to it and rebuilds with the other theme.
final ValueNotifier<AyaMode> ayaMode = ValueNotifier<AyaMode>(AyaMode.dark);

/// The stored key the chosen palette lives under.
const String ayaThemeModeKey = 'aya_theme_mode';

/// Reads the stored palette. Anything unknown, and a fresh install, is the
/// dark palette the app has always shipped.
AyaMode ayaModeFromStorage(String? stored) =>
    (stored == 'dew' || stored == 'cream') ? AyaMode.dew : AyaMode.dark;

/// Design tokens for the Al-Nada redesign.
///
/// Every value here comes from the designer's sheet. Screens read these
/// constants instead of inventing colours, sizes or radii, so a change to the
/// look is a change in this one file.
class Aya {
  /// The mushaf face: the King Fahd Complex QPC Hafs font, which is the face
  /// the Complex's own Quran text is drawn in. [mushafFallback] carries the
  /// faces the reader falls back to if it is missing, so an ayah is never
  /// drawn as empty boxes.
  static const String mushafFamily = 'KFGQPC Hafs';
  static const List<String> mushafFallback = <String>['NotoNaskhArabic'];

  /// Opaque surface for a floating menu. [cardFill] is a 3.5% white overlay
  /// meant to sit on [ground]; painting a dropdown with it makes the menu
  /// see-through, so the sheet's own labels show through the list.
  static Color get popupFill => panelTop;

  /// Fill, radius and hairline of a floating menu, matching the sheets.
  static ShapeBorder get popupShape => RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(radiusRow)),
        side: BorderSide(color: hairline),
      );

  /// Faces that may draw ayah text, in picker order. Only the King Fahd face
  /// qualifies: the QPC marks in the bundled database are cut for it, and any
  /// other face draws them wrong. The font files stay in assets/fonts and
  /// pubspec.yaml, so adding a face here is the one line that brings its row
  /// back in settings, the reader sheet and page mode.
  static const List<AyahFontFace> ayahFonts = <AyahFontFace>[
    AyahFontFace(mushafFamily, 'font-qpc-hafs', 'مصحف المدينة', 'KFGQPC Hafs'),
  ];

  /// The QPC Hafs face sits a little smaller with looser lines than Amiri:
  /// at Amiri's size its marks crowd the line above. Every place that draws an
  /// ayah in [mushafFamily] takes these two numbers, so the reader, the share
  /// card and the Quran search cannot drift apart.
  static const double mushafScale = 0.97;
  static const double mushafLineHeight = 2.35;

  /// The smallest an ayah may be drawn in the mushaf face. Below this the QPC
  /// marks start to close up on each other, which is worse than a smaller page.
  static const double mushafMinSize = 20;

  /// The smallest reader scale that still reaches [mushafMinSize] at the
  /// reader's 22px body text, so the size controls cannot go under the floor.
  static const double mushafMinMultiplier = 0.95;

  Aya._();

  /// The palette the app is drawing with.
  static AyaMode get mode => ayaMode.value;

  // ---------------------------------------------------------------- ground
  //
  // Two palettes, one set of names. The app was built in the deep green
  // ground below; the warm cream one sits beside it and is picked in settings.
  // Every token is a getter through [mode], so a screen that reads Aya.gold
  // reads the gold of whichever palette the app is in, and nothing that reads
  // a token has to know which one that is.
  static const Color _darkGround = Color(0xFF04150F);
  static const Color _darkGroundDeep = Color(0xFF020F0A);
  static const Color _darkGroundGlow = Color(0xFF1F5F46);
  static const Color _darkPanelTop = Color(0xFF072019);
  static const Color _darkPanelBottom = Color(0xFF0A2A20);
  static const Color _darkCardFill = Color(0x09FFFFFF);
  static const Color _darkHairline = Color(0x29E3C08A);
  static const Color _darkGold = Color(0xFFE3C08A);
  static const Color _darkGoldLight = Color(0xFFF8E6C2);
  static const Color _darkGoldMid = Color(0xFFC9A25F);
  static const Color _darkGoldDim = Color(0xFF8A6C3C);
  static const Color _darkTextPrimary = Color(0xFFF1EBDD);
  static const Color _darkTextSecondary = Color(0xFF8CA396);
  static const Color _darkTextTertiary = Color(0xFF7F9187);
  static const Color _darkDanger = Color(0xFFC47871);
  static const Color _darkSkyline = Color(0xF2071A12);

  // «ندى بارد» (cool dew), the day palette chosen on 2026-12-11: a sage
  // ground, deep-green action, and gold kept for the sacred and the
  // ornamental. Every pair below is measured against _dewGround; the numbers
  // in the comments come from the design pass.
  static const Color _dewGround = Color(0xFFEDF2EE);
  static const Color _dewGroundDeep = Color(0xFFE6EDE8);
  static const Color _dewGroundGlow = Color(0xFFC6DACE);
  static const Color _dewPanelTop = Color(0xFFFFFFFF);
  static const Color _dewPanelBottom = Color(0xFFDDE9E2);
  static const Color _dewCardFill = Color(0xF2FFFFFF);
  static const Color _dewHairline = Color(0x330F5238);
  static const Color _dewGold = Color(0xFF7B5C12);
  static const Color _dewGoldLight = Color(0xFFA8832F);
  static const Color _dewGoldMid = Color(0xFF83601C);
  static const Color _dewGoldDim = Color(0xFFB99B63);
  static const Color _dewTextPrimary = Color(0xFF0E2A1F);
  static const Color _dewTextSecondary = Color(0xFF4A6356);
  static const Color _dewTextTertiary = Color(0xFF576B61);
  static const Color _dewDanger = Color(0xFFA33F35);
  static const Color _dewSkyline = Color(0xF27FA391);
  static const Color _dewBandFill = Color(0xFFFFFFFF);
  static const Color _darkBandFill = Color(0x1AE3C08A);

  static bool get _dew => mode == AyaMode.dew;

  /// The one place the system bar style comes from.
  ///
  /// Every route needs it: the status bar icons must be dark on the dew page
  /// and light on the night one. It is applied twice on purpose, from the theme
  /// for every AppBar (an AppBar installs its own annotation and would
  /// otherwise win with a style of its own) and from the widget that wraps the
  /// whole app, so a screen that draws no AppBar is covered too.
  static SystemUiOverlayStyle get systemBars {
    final bool dark = !_dew;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      // iOS reads this one, Android the line above; both must agree.
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: ground,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
    );
  }

  static Color get ground => _dew ? _dewGround : _darkGround;

  /// The ground taken one step deeper. Long-form text sits on this instead of
  /// on a lift, so legibility comes from a surface further from the text: on
  /// the dark palette a darker green, on the cream one a deeper cream.
  static Color get groundDeep => _dew ? _dewGroundDeep : _darkGroundDeep;
  static Color get groundGlow => _dew ? _dewGroundGlow : _darkGroundGlow;
  static Color get bandFill => _dew ? _dewBandFill : _darkBandFill;

  static Color get panelTop => _dew ? _dewPanelTop : _darkPanelTop;
  static Color get panelBottom => _dew ? _dewPanelBottom : _darkPanelBottom;

  /// A card's fill over the ground: white at 3.5% on the dark palette, warm
  /// ink at 5% on the cream one, so a card reads as a lift on either.
  static Color get cardFill => _dew ? _dewCardFill : _darkCardFill;

  /// The gold hairline every card and sheet is drawn with.
  static Color get hairline => _dew ? _dewHairline : _darkHairline;

  // ------------------------------------------------------------------ gold
  static Color get gold => _dew ? _dewGold : _darkGold;
  static Color get goldLight => _dew ? _dewGoldLight : _darkGoldLight;
  static Color get goldMid => _dew ? _dewGoldMid : _darkGoldMid;
  static Color get goldDim => _dew ? _dewGoldDim : _darkGoldDim;

  // ------------------------------------------------------------------ text
  static Color get textPrimary => _dew ? _dewTextPrimary : _darkTextPrimary;
  static Color get textSecondary =>
      _dew ? _dewTextSecondary : _darkTextSecondary;
  static Color get textTertiary =>
      _dew ? _dewTextTertiary : _darkTextTertiary;

  /// The one destructive action in the app.
  static Color get danger => _dew ? _dewDanger : _darkDanger;

  // ------------------------------------------------------------- the source
  //
  // The citation under a dhikr is the line that decides whether the card is
  // trusted, so it is not drawn as a caption: it is body-sized, it sits in its
  // own bordered panel, and its colour clears 7:1 on the ground it is printed
  // on (13.7:1 on the dark ground, 11.2:1 on the cream one).
  static const Color _darkSourceText = Color(0xFFE4DCC7);
  static const Color _dewSourceText = Color(0xFF22362B);
  static const Color _darkSourceFill = Color(0x14E3C08A);
  static const Color _dewSourceFill = Color(0x14A8832F);
  static const Color _darkSourceBorder = Color(0x59E3C08A);
  static const Color _dewSourceBorder = Color(0x59A8832F);

  static Color get sourceText => _dew ? _dewSourceText : _darkSourceText;
  static Color get sourceFill => _dew ? _dewSourceFill : _darkSourceFill;
  static Color get sourceBorder =>
      _dew ? _dewSourceBorder : _darkSourceBorder;

  /// The silhouette inside the next-prayer card. On the dark palette it is the
  /// ground taken almost to black, so the card reads as a dusk skyline. On the
  /// cream palette that same shape in ink would swallow the five prayer times
  /// printed on it, so it becomes warm sand and the times stay ink.
  static Color get skyline => _dew ? _dewSkyline : _darkSkyline;

  // ------------------------------------------------------- action and ink
  //
  // The dew palette splits two jobs gold did alone: action (buttons, switch,
  // slider, selection) is the deep green, while gold stays the sacred and
  // ornamental ink. On the dark palette both are the gold the app shipped.
  static const Color _darkPrimary = Color(0xFFE3C08A);
  static const Color _dewPrimary = Color(0xFF0F5238);
  static const Color _darkOnPrimary = Color(0xFF04150F);
  static const Color _dewOnPrimary = Color(0xFFFFFFFF);

  static Color get primary => _dew ? _dewPrimary : _darkPrimary;
  static Color get onPrimary => _dew ? _dewOnPrimary : _darkOnPrimary;

  /// The ink an ayah is drawn in, on its own token so the Quran text stops
  /// following [textPrimary] by accident.
  static const Color _darkMushafInk = Color(0xFFF1EBDD);
  static const Color _dewMushafInk = Color(0xFF12281E);
  static Color get mushafInk => _dew ? _dewMushafInk : _darkMushafInk;

  /// Long-form reading surfaces sit on their own page colour rather than the
  /// screen ground, so a book reads as paper.
  static const Color _darkReadingPage = Color(0xFF020F0A);
  static const Color _dewReadingPage = Color(0xFFFBFCFA);
  static const Color _darkReadingInk = Color(0xFFF1EBDD);
  static const Color _dewReadingInk = Color(0xFF12281E);
  static const Color _darkReadingInk2 = Color(0xFFA9B8AD);
  static const Color _dewReadingInk2 = Color(0xFF43594C);
  static const Color _darkReadingRule = Color(0x1FE3C08A);
  static const Color _dewReadingRule = Color(0x240F5238);
  static const Color _darkReadingQuote = Color(0x0FE3C08A);
  static const Color _dewReadingQuote = Color(0x0D0F5238);

  static Color get readingPage => _dew ? _dewReadingPage : _darkReadingPage;
  static Color get readingInk => _dew ? _dewReadingInk : _darkReadingInk;
  static Color get readingInk2 => _dew ? _dewReadingInk2 : _darkReadingInk2;
  static Color get readingRule => _dew ? _dewReadingRule : _darkReadingRule;
  static Color get readingQuote => _dew ? _dewReadingQuote : _darkReadingQuote;

  /// Overlays and native accents that used to be literals, so the palette
  /// reaches the slider, the text selection and the notifications.
  static const Color _darkSliderOverlay = Color(0x22E3C08A);
  static const Color _dewSliderOverlay = Color(0x220F5238);
  static const Color _darkSelection = Color(0x33E3C08A);
  static const Color _dewSelection = Color(0x330F5238);
  static const Color _darkMediaNotificationAccent = Color(0xFFE5C158);
  static const Color _dewMediaNotificationAccent = Color(0xFF7B5C12);
  static const Color _darkLockscreenAdhanGold = Color(0xFFE3C08A);
  static const Color _dewLockscreenAdhanGold = Color(0xFF7B5C12);

  static Color get sliderOverlay =>
      _dew ? _dewSliderOverlay : _darkSliderOverlay;
  static Color get selection => _dew ? _dewSelection : _darkSelection;
  static Color get mediaNotificationAccent =>
      _dew ? _dewMediaNotificationAccent : _darkMediaNotificationAccent;
  static Color get lockscreenAdhanGold =>
      _dew ? _dewLockscreenAdhanGold : _darkLockscreenAdhanGold;

  // ------------------------------------------------------------- families
  static const String kufiFamily = 'NotoKufiArabic';
  static const String sansFamily = 'NotoSansArabic';
  static const String naskhFamily = 'NotoNaskhArabic';

  /// The naskh face that draws a vocalised body which is not a verse. Wider and
  /// more calligraphic than the sans face, and its marks sit on the letters.
  // The name must match the family in pubspec.yaml exactly, space included.
  // It did not, so every string asking for this face fell through to the
  // fallback and the adhkar were drawn in a face nobody chose.
  static const String scriptureFamily = 'Scheherazade New';

  /// The display face, kept for lettering that carries no harakat: surah names,
  /// the wordmark on the splash screen. It is the face that floats its marks, so
  /// it must never draw vocalised text.
  static const String displayFamily = 'Amiri';

  // ------------------------------------------------------------- tracking
  /// Letter spacing for a line that may be Arabic. Arabic is cursive: any
  /// nonzero tracking pulls the joins apart and the word falls into separate
  /// glyphs, so the script gets 0 and Latin keeps the value it asks for. Every
  /// spaced site in the app goes through here rather than writing a number.
  static double tracking(double latin) =>
      0.0;

  // --------------------------------------------------------------- shapes
  static const double radiusHero = 26;
  static const double radiusCard = 19;
  static const double radiusRow = 17;
  static const double radiusIconTile = 12;
  static const double radiusPill = 7;
  static const double radiusButton = 16;
  static const double navHeight = 82;

  // -------------------------------------------------------------- spacing
  static const double unit = 4;
  static const double gutter = 14;
  static const double cardPadding = 15;
  static const double groupGap = 10;
  static const double sectionGap = 20;

  // ------------------------------------------------------------ gradients
  static const List<Color> _darkNumberGradient = <Color>[
    Color(0xFFFBEFD3),
    Color(0xFFEFD4A2),
    Color(0xFFD9B478),
    Color(0xFFB98F49),
  ];
  static const List<Color> _dewNumberGradient = <Color>[
    Color(0xFF0A3D2A),
    Color(0xFF0F5238),
    Color(0xFF1B6B4B),
    Color(0xFF2A8260),
  ];

  /// Big numbers: countdown, tasbih count, qibla degrees.
  static LinearGradient get numberGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: _dew ? _dewNumberGradient : _darkNumberGradient,
        stops: const [0.0, 0.38, 0.72, 1.0],
      );

  static LinearGradient get panelGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [panelTop, panelBottom],
      );

  /// The soft wash at the top of every screen: a green glow on the dark
  /// palette, a warm sand one on the cream palette.
  static RadialGradient get topGlow => RadialGradient(
        center: const Alignment(0, -1.02),
        radius: 1.15,
        colors: _dew
            ? const [Color(0x8CD8E8DF), Color(0x00D8E8DF)]
            : const [Color(0x8C1F5F46), Color(0x001F5F46)],
        stops: const [0.0, 1.0],
      );

  /// The faint gold wash at the very bottom.
  static RadialGradient get bottomGlow => RadialGradient(
        center: const Alignment(0, 1.06),
        radius: 0.85,
        colors: _dew
            ? const [Color(0x1AA8832F), Color(0x00A8832F)]
            : const [Color(0x1AE3C08A), Color(0x00E3C08A)],
        stops: const [0.0, 1.0],
      );

  // ---------------------------------------------------------------- type
  static TextStyle _style(
    String family,
    double size, {
    double weight = 500,
    Color? color,
    double? height,
    double? letterSpacing,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? textPrimary,
      fontWeight: _weight(weight),
      fontVariations: [FontVariation('wght', weight)],
      fontFeatures: tabular ? [FontFeature.tabularFigures()] : null,
    );
  }

  static FontWeight _weight(double w) {
    if (w >= 800) return FontWeight.w800;
    if (w >= 700) return FontWeight.w700;
    if (w >= 600) return FontWeight.w600;
    if (w >= 500) return FontWeight.w500;
    if (w >= 400) return FontWeight.w400;
    if (w >= 300) return FontWeight.w300;
    return FontWeight.w200;
  }

  /// Noto Kufi Arabic, for titles and labels.
  static TextStyle kufi(
    double size, {
    double weight = 600,
    Color? color,
    double? height,
    double? letterSpacing,
  }) => _style(
    kufiFamily,
    size,
    weight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  /// Noto Sans Arabic, for numbers, values and small labels.
  static TextStyle sans(
    double size, {
    double weight = 500,
    Color? color,
    double? height,
    double? letterSpacing,
    bool tabular = false,
  }) => _style(
    sansFamily,
    size,
    weight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    tabular: tabular,
  );

  /// Noto Naskh Arabic, for scripture: ayah, dhikr, hadith.
  static TextStyle naskh(
    double size, {
    double weight = 400,
    Color? color,
    double? height,
  }) => _style(naskhFamily, size, weight: weight, color: color, height: height);

  /// The codepoints only Uthmani Quran text carries: alef wasla, the maddah,
  /// the Quranic annotation signs and the small high letters. A body that
  /// contains any of them is a verse, not a du'a.
  /// Codepoints that only Uthmani Quran text carries, so the text decides
  /// whether it is a verse and no screen has to guess.
  ///
  /// U+0653 maddah above is deliberately absent. The corpus stores the
  /// alef-madda decomposed as U+0627 U+0653, because the King Fahd face has no
  /// U+0622, so U+0653 now appears in 24 du'a entries as well and would drag
  /// them onto the mushaf face. sw16 used to match on it alone; it is an
  /// instruction ("recite Alif Lam Mim Tanzil and Tabarak"), not a verse.
  static const Set<int> uthmaniOnly = <int>{
    0x0671, 0x06D6, 0x06DA, 0x06E1, 0x06E2, 0x08F0, 0x08F1, 0x08F2,
  };

  static bool isQuranic(String text) {
    for (final rune in text.runes) {
      if (uthmaniOnly.contains(rune)) return true;
    }
    return false;
  }

  /// The face for a body of vocalised Arabic, decided from the text itself so
  /// no screen has to guess and the rule cannot drift between them. A verse
  /// goes on the King Fahd face, which is the only face the QPC marks are cut
  /// for, with the naskh face behind it for the punctuation that face does not
  /// carry. Everything else goes on [scriptureFamily]. [isArabic] false returns
  /// [base] untouched, so a bilingual screen keeps inheriting for its English
  /// line.
  static TextStyle scripture(
    String text,
    TextStyle base, {
    bool isArabic = true,
  }) {
    if (!isArabic) return base;
    if (!isQuranic(text)) {
      return base.copyWith(
        fontFamily: scriptureFamily,
        fontFamilyFallback: null,
      );
    }
    return quran(base);
  }

  /// The mushaf face itself, for a fixed verse the codepoint predicate cannot
  /// see. The basmala on About carries only U+0670, which du'a text carries
  /// too, so the call site names the face instead of the text deciding it.
  static TextStyle quran(TextStyle base) => base.copyWith(
        fontFamily: mushafFamily,
        fontFamilyFallback: const <String>[naskhFamily],
        // The King Fahd face ships one weight. A bold request would be
        // synthesised over the QPC marks, so a verse keeps its own weight.
        fontWeight: FontWeight.normal,
      );

  /// A vocalised name that is not a verse body: a surah name, a book title.
  /// Always [scriptureFamily], never the mushaf face. The predicate reads the
  /// text, and «سُورَةُ آلِ عِمۡرَانَ» carries an Uthmani mark, so a name sent
  /// through [scripture] would jump to the one-weight mushaf face and stop
  /// matching its neighbours in the same list.
  static TextStyle name(TextStyle base) => base.copyWith(
        fontFamily: scriptureFamily,
        fontFamilyFallback: null,
      );

  // The named roles from the sheet.
  static TextStyle get screenTitle => kufi(22, weight: 700);
  static TextStyle get heroName => kufi(31, weight: 700, color: gold);
  static TextStyle get tasbihCount => sans(106, weight: 300);
  static TextStyle get countdown => sans(42, weight: 300);
  static TextStyle get degrees => sans(46, weight: 300);
  static TextStyle get cardTitle => kufi(17, weight: 700);
  static TextStyle get rowTitle => kufi(14.5, weight: 500);
  static TextStyle get eyebrow =>
      sans(9.5, weight: 500, color: goldMid, letterSpacing: 1.4);
  static TextStyle get value => sans(13, weight: 500, tabular: true);
  static TextStyle get timeValue => sans(14, weight: 500, tabular: true);
  static TextStyle get caption =>
      sans(9.5, weight: 400, color: textSecondary, tabular: true);
  static TextStyle get ayah => naskh(19, height: 2.05);

  /// An ayah at an explicit size, in the one face allowed to draw ayah text.
  /// The family comes from [ayahFonts], and the size never goes under
  /// [mushafMinSize]: below it the QPC marks run together.
  static TextStyle ayahStyle(
    double size, {
    Color? color,
    FontWeight? fontWeight,
  }) {
    final double scaled = size * mushafScale;
    return TextStyle(
      fontFamily: ayahFonts.first.family,
      fontFamilyFallback: mushafFallback,
      fontSize: scaled < mushafMinSize ? mushafMinSize : scaled,
      height: mushafLineHeight,
      color: color,
      // The King Fahd face ships one weight, so a bold request would be
      // synthesised over the QPC marks and smear them. A verse keeps its own
      // weight whatever the call site asks for, the same rule [quran] applies.
      fontWeight: FontWeight.normal,
      // Explicit: a TextStyle merges over the ambient DefaultTextStyle, so an
      // inherited underline would draw a rule through every ayah line.
      decoration: TextDecoration.none,
    );
  }

  /// An ayah drawn in the mushaf face at the reader's scale, for surfaces
  /// outside the reader such as the daily verse card. The reader builds its
  /// own style because the size there follows the user's setting.
  static TextStyle get ayahMushaf => ayahStyle(19, color: textPrimary);
  static TextStyle get dhikr =>
      _style(scriptureFamily, 16.5, weight: 400, height: 2.0);
  static TextStyle get hadith =>
      _style(scriptureFamily, 15.5, weight: 400, height: 1.95);
  static TextStyle get latinName =>
      sans(9, weight: 400, color: textTertiary, letterSpacing: 0.4);
}

/// One switch for the digits.
///
/// The design uses Latin digits everywhere. Flipping [arabicIndic] to true
/// renders Arabic-Indic digits across the app, because every number on screen
/// is formatted through here.
class AyaNum {
  AyaNum._();

  static const bool arabicIndic = false;

  static const List<String> _latin = [
    '0',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
  ];
  static const List<String> _eastern = [
    '\u0660',
    '\u0661',
    '\u0662',
    '\u0663',
    '\u0664',
    '\u0665',
    '\u0666',
    '\u0667',
    '\u0668',
    '\u0669',
  ];

  /// Formats any value as a digit string.
  static String of(Object? value) {
    final text = value?.toString() ?? '';
    if (!arabicIndic) return text;
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      final index = _latin.indexOf(ch);
      buffer.write(index < 0 ? ch : _eastern[index]);
    }
    return buffer.toString();
  }

  /// Pads a number to two digits, then formats it.
  static String pad2(int value) => of(value.toString().padLeft(2, '0'));
}

// ---------------------------------------------------------------------------
// Shared surfaces
// ---------------------------------------------------------------------------

/// The green ground with its top wash and the faint gold at the bottom.
class AyaBackground extends StatelessWidget {
  final Widget child;

  const AyaBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      // The ground one step deeper: every card is a translucent lift over it,
      // so a darker ground lifts the cards without lightening anything.
      color: Aya.groundDeep,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: Aya.topGlow),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: Aya.bottomGlow),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// A card: 3.5% white lift, one hairline, no shadow.
class AyaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? gradient;
  final Color? fill;
  final VoidCallback? onTap;

  const AyaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Aya.cardPadding),
    this.radius = Aya.radiusCard,
    this.gradient,
    this.fill,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (fill ?? Aya.cardFill) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Aya.hairline, width: 1),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}

/// A 36x36 gold icon tile, used at the start of a row.
class AyaIconTile extends StatelessWidget {
  final IconData icon;
  final double size;

  const AyaIconTile({super.key, required this.icon, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Aya.radiusIconTile),
        border: Border.all(color: Aya.gold.withValues(alpha: 0.22), width: 1),
      ),
      child: Icon(
        icon,
        size: size * 0.46,
        color: Aya.gold.withValues(alpha: 0.72),
      ),
    );
  }
}

/// The small gold section label above a group.
class AyaEyebrow extends StatelessWidget {
  final String text;
  final Color? color;
  final TextAlign? align;

  const AyaEyebrow(this.text, {super.key, this.color, this.align});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: Aya.eyebrow.copyWith(color: color),
    );
  }
}

/// The chevron that closes a row, gold at 42%.
class AyaChevron extends StatelessWidget {
  final double size;

  const AyaChevron({super.key, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.chevron_left,
      size: size,
      color: Aya.gold.withValues(alpha: 0.42),
    );
  }
}

/// A primary row: icon tile, title, optional sub-line, chevron.
class AyaRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showChevron;
  final Color? titleColor;
  final bool dim;

  /// True inside an [AyaGroup], which already draws the card: the row keeps
  /// its padding and drops its own fill and hairline.
  final bool flat;

  const AyaRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.showChevron = true,
    this.titleColor,
    this.dim = false,
    this.flat = false,
  });

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: flat
          ? null
          : BoxDecoration(
              color: Aya.cardFill,
              borderRadius: BorderRadius.circular(Aya.radiusRow),
              border: Border.all(color: Aya.hairline, width: 1),
            ),
      child: Row(
        children: [
          Opacity(opacity: dim ? 0.45 : 1, child: AyaIconTile(icon: icon)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Aya.rowTitle.copyWith(
                    color: titleColor ?? Aya.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Aya.sans(9.5, weight: 400, color: Aya.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing ?? (showChevron ? const AyaChevron() : const SizedBox.shrink()),
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Aya.radiusRow),
        child: row,
      ),
    );
  }
}

/// Rows stacked inside one card, separated by hairlines.
class AyaGroup extends StatelessWidget {
  final List<Widget> children;

  const AyaGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          Divider(
            height: 1,
            thickness: 1,
            indent: 12,
            endIndent: 12,
            color: Aya.hairline,
          ),
        );
      }
      rows.add(children[i]);
    }
    return AyaCard(
      padding: EdgeInsets.zero,
      child: Column(children: rows),
    );
  }
}

/// The quiet action under a group: المزيد.
class AyaQuietAction extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const AyaQuietAction({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Aya.radiusPill),
        child: SizedBox(
          height: 34,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: Aya.sans(11, weight: 500, color: Aya.textSecondary),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_left,
                size: 12,
                color: Aya.gold.withValues(alpha: 0.42),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How an [AyaPrimaryButton] is painted.
enum AyaButtonVariant {
  /// Solid action colour with the on-colour ink.
  filled,

  /// The same shape and type, outlined in the action colour.
  outline,
}

/// The one primary button on a screen.
///
/// Action is [Aya.primary] and its [Aya.onPrimary] ink: the deep green on the
/// dew palette, the gold on the dark one. Gold stays the ink for sacred text,
/// so a button never borrows it for a fill.
class AyaPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final AyaButtonVariant variant;

  /// The smaller shape, for a row of two or three actions inside a card.
  final bool compact;

  const AyaPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.variant = AyaButtonVariant.filled,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool filled = variant == AyaButtonVariant.filled;
    final Color ink = filled ? Aya.onPrimary : Aya.primary;
    final double radius = compact ? 12 : Aya.radiusButton;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          height: compact ? 44 : 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? Aya.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: filled
                  ? Aya.primary
                  : Aya.primary.withValues(alpha: 0.55),
              width: filled ? 1 : 1.4,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 16 : 18, color: ink),
                SizedBox(width: compact ? 6 : 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Aya.kufi(
                    compact ? 12.5 : 14,
                    weight: 600,
                    color: ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The square icon button used in every screen header.
class AyaSquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;

  const AyaSquareButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Aya.hairline, width: 1),
          ),
          child: Icon(icon, size: 18, color: Aya.textPrimary),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// The centred title header used by the inner screens.
class AyaTopBar extends StatelessWidget {
  final String title;
  final Widget? leading;
  final Widget? trailing;

  const AyaTopBar({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Aya.gutter,
        8,
        Aya.gutter,
        10,
      ),
      child: Row(
        children: [
          if (trailing != null) trailing! else const SizedBox(width: 40),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Aya.screenTitle,
            ),
          ),
          if (leading != null) leading! else const SizedBox(width: 40),
        ],
      ),
    );
  }
}

/// A small rounded pill, used for meta chips and counters.
class AyaPill extends StatelessWidget {
  final String text;
  final bool highlighted;

  const AyaPill({super.key, required this.text, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlighted ? Aya.gold.withValues(alpha: 0.07) : Aya.cardFill,
        borderRadius: BorderRadius.circular(Aya.radiusPill),
        border: Border.all(
          color: highlighted
              ? Aya.gold.withValues(alpha: 0.30)
              : Aya.hairline,
          width: 1,
        ),
      ),
      child: Text(
        text,
        style: Aya.sans(
          10,
          weight: 500,
          color: highlighted ? Aya.goldMid : Aya.textSecondary,
          tabular: true,
        ),
      ),
    );
  }
}

/// One face the ayah picker may offer: the font family passed to the text
/// style, the value stored under `quran_font`, and its two labels.
class AyahFontFace {
  final String family;
  final String key;
  final String labelAr;
  final String labelEn;

  const AyahFontFace(this.family, this.key, this.labelAr, this.labelEn);
}

/// The source line under a dhikr, in the panel that separates it from the text
/// above it. One widget for every card that cites a source, so the two tabs
/// cannot drift apart.
class AyaSourceLine extends StatelessWidget {
  final String text;

  const AyaSourceLine(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      // Room above and below the glyphs, not only between the lines: Arabic
      // alefs, maddas and the diacritics over a letter ride above the line
      // box, so the panel has to clear them or the first line touches the
      // border. 1.8 of line height is what the ayah text itself gets.
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: Aya.sourceFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Aya.sourceBorder),
      ),
      child: Text(
        text,
        textAlign: TextAlign.start,
        textHeightBehavior: const TextHeightBehavior(
          leadingDistribution: TextLeadingDistribution.even,
        ),
        style: Aya.sans(12, weight: 500, color: Aya.sourceText, height: 1.8),
      ),
    );
  }
}

/// Stands in for a widget that threw while building, so nothing a developer
/// would read is ever shown to the user.
class AyaBuildFailureNotice extends StatelessWidget {
  const AyaBuildFailureNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Aya.cardFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Aya.hairline, width: 1),
      ),
      child: Text(
        'تعذر عرض هذا الجزء.',
        textAlign: TextAlign.center,
        style: Aya.caption,
      ),
    );
  }
}
