

import 'package:flutter/material.dart';

import '../theme/aya_design.dart';
import '../utils/arabic_reference.dart';

/// The four card styles he picks from at share time.
enum ShareCardTheme { darkGold, emerald, royalNavy, parchment }

/// The colours one card style paints with.
///
/// One source for every card: the dua card, the hadith card and the
/// prayer-guide card read the same palette, so a style looks the same whatever
/// it carries.
class ShareCardStyle {
  final LinearGradient background;
  final Color accent;
  final Color text;
  final Color subtitle;

  /// ورقي is a light card: text on it is dark, and content that draws its own
  /// panel has to deepen the paper a little instead of lifting it.
  final bool isLight;

  const ShareCardStyle({
    required this.background,
    required this.accent,
    required this.text,
    required this.subtitle,
    required this.isLight,
  });

  static ShareCardStyle of(ShareCardTheme theme) {
    switch (theme) {
      case ShareCardTheme.darkGold:
        return const ShareCardStyle(
          background: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF101720), Color(0xFF1D2733)],
          ),
          accent: Aya.gold,
          text: Aya.textPrimary,
          subtitle: Aya.textSecondary,
          isLight: false,
        );
      case ShareCardTheme.emerald:
        return const ShareCardStyle(
          background: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B2118), Color(0xFF153B2B)],
          ),
          accent: Aya.gold,
          text: Aya.textPrimary,
          subtitle: Aya.textSecondary,
          isLight: false,
        );
      case ShareCardTheme.royalNavy:
        return const ShareCardStyle(
          background: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A1726), Color(0xFF162F49)],
          ),
          accent: Aya.gold,
          text: Aya.textPrimary,
          subtitle: Aya.textSecondary,
          isLight: false,
        );
      case ShareCardTheme.parchment:
        return const ShareCardStyle(
          background: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFDFAF1), Color(0xFFF1E8D4)],
          ),
          accent: Color(0xFF8B5E3C),
          text: Color(0xFF2C221E),
          subtitle: Color(0xFF5C4033),
          isLight: true,
        );
    }
  }
}

/// How one line of a card is set. The role decides font, size and colour, so a
/// line never carries its own styling and two cards cannot drift apart.
enum ShareLineRole {
  /// Arabic Qur'an, dua or dhikr: the King Fahd face, large. [mushafFallback]
  /// carries any letter that face does not have.
  quote,

  /// Arabic explanation.
  prose,

  /// Latin body text.
  latin,

  /// Latin translation, set back a step.
  translation,

  /// A reference, a footnote, a source line.
  small,

  /// Where the four schools differ.
  diff,
}

/// One line inside a [ShareBlock].
class ShareLine {
  final String text;
  final ShareLineRole role;

  /// Space above this line, inside its block.
  final double gapBefore;

  const ShareLine(this.text, this.role, {this.gapBefore = 0});
}

/// One block of the card body: a run of lines, optionally inside a panel or
/// under a hairline divider.
class ShareBlock {
  final List<ShareLine> lines;
  final bool panel;
  final bool dividerBefore;

  const ShareBlock(
    this.lines, {
    this.panel = false,
    this.dividerBefore = false,
  });
}

/// A shared card: one frame and one sizing rule, whatever it carries.
///
/// The frame is fixed at 1080 wide. The body is measured at every rung of
/// [ladder] and the card takes the widest rung that still fits [maxHeight]: a
/// short body fills a [minHeight] card instead of leaving it mostly empty, a
/// long body makes the card taller, and a body that would still overflow at the
/// narrowest rung is scaled down the rest of the way rather than clipped. The
/// same rule sizes the dua card, the hadith card and the prayer-guide card, so
/// there is one place where a card can be too tall or too empty.
class ShareCardCanvas extends StatelessWidget {
  final String header;
  final List<ShareBlock> blocks;
  final ShareCardStyle style;
  final bool isArabic;

  const ShareCardCanvas({
    super.key,
    required this.header,
    required this.blocks,
    required this.style,
    required this.isArabic,
  });

  static const double cardWidth = 1080;
  static const double _inset = 48;
  static const double _inner = cardWidth - 2 * _inset; // 984
  static const double _header = 96;
  static const double _footer = 40;
  static const double _gap = 24;
  static const double _panelPad = 26;
  static const double _panelBorder = 2;
  static const double _blockGap = 24;

  /// The card is 9:16 because it is posted to WhatsApp status and TikTok
  /// stories. It is always this tall: a long passage steps down to fit, it
  /// never makes the card taller.
  static const double cardHeight = 1920;

  /// What the body may occupy between the header and the footer.
  static const double slot = cardHeight - chrome;

  /// Everything that is not the body: insets, header, footer and the two gaps.
  static const double chrome =
      2 * _inset + _header + _footer + 2 * _gap; // 280

  /// Multipliers tried widest first. 1.9 is the cap, so a two-line card grows to
  /// a heading and not a billboard.
  static const List<double> ladder = [
    2.2,
    2.05,
    1.9,
    1.75,
    1.6,
    1.45,
    1.3,
    1.15,
    1.0,
    0.9,
    0.8,
    0.72,
    0.64,
  ];

  TextStyle _styleFor(ShareLineRole role, double s) {
    switch (role) {
      case ShareLineRole.quote:
        return TextStyle(
          fontFamily: Aya.mushafFamily,
          fontFamilyFallback: Aya.mushafFallback,
          fontSize: 44 * s * Aya.mushafScale,
          height: Aya.mushafLineHeight,
          // The King Fahd face ships one weight, so w700 is synthesised over the
          // QPC marks and smears them. This is the largest text on the card, so
          // it is the most visible place the one-weight rule was broken.
          fontWeight: FontWeight.normal,
          color: style.text,
        );
      case ShareLineRole.prose:
        return TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 30 * s,
          height: 1.8,
          color: style.text,
        );
      case ShareLineRole.latin:
        return TextStyle(
          fontFamily: Aya.sansFamily,
          fontSize: 28 * s,
          height: 1.55,
          color: style.text,
        );
      case ShareLineRole.translation:
        return TextStyle(
          fontFamily: Aya.sansFamily,
          fontSize: 26 * s,
          height: 1.6,
          fontStyle: FontStyle.italic,
          color: style.subtitle,
        );
      case ShareLineRole.small:
        return TextStyle(
          fontFamily: Aya.sansFamily,
          fontSize: 22 * s,
          height: 1.5,
          color: style.text,
        );
      case ShareLineRole.diff:
        return TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 26 * s,
          height: 1.65,
          color: style.text,
        );
    }
  }

  /// A line of Latin text inside an Arabic card still runs left to right: an
  /// RTL paragraph would put its full stop at the start of the line.
  ///
  /// The direction comes from the first strong character, never from the mere
  /// presence of an Arabic one: Arabic-Indic digits (U+0660-U+0669 and
  /// U+06F0-U+06F9) live inside the Arabic block, so a Latin-leading line that
  /// carries an ayah number, such as "Al-Baqara ٢٥٥", used to be laid out right
  /// to left and its full stop landed at the wrong end. Digits never decide.
  @visibleForTesting
  static TextDirection lineDirection(String text, TextDirection fallback) {
    for (final rune in text.runes) {
      if (_strongArabic.hasMatch(String.fromCharCode(rune))) return fallback;
      if (_strongLatin.hasMatch(String.fromCharCode(rune))) {
        return TextDirection.ltr;
      }
    }
    return TextDirection.ltr;
  }

  static final RegExp _strongArabic =
      RegExp(r'[\u0621-\u064A\u066E-\u06D3\u06FA-\u06FF]');
  static final RegExp _strongLatin = RegExp(r'[A-Za-z]');

  static double _textHeight(
    String text,
    TextStyle textStyle,
    double width,
    TextDirection dir,
  ) {
    if (text.isEmpty) return 0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: dir,
      textAlign: TextAlign.center,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  /// Lays the body out at [s] times the base sizes and returns the widgets with
  /// the height they need, so the rung that is chosen and the rung that is drawn
  /// can never disagree.
  ({List<Widget> children, double height}) _build(
    double s,
    TextDirection dir,
  ) {
    final pad = _panelPad * s;
    final gap = _blockGap * s;
    final children = <Widget>[];
    var height = 0.0;

    for (final block in blocks) {
      final textWidth = block.panel ? _inner - 2 * pad - 2 * _panelBorder : _inner;

      if (height > 0) {
        children.add(SizedBox(height: gap));
        height += gap;
      }

      if (block.dividerBefore) {
        children.add(SizedBox(height: 18 * s));
        children.add(
          Divider(
            height: 1.5,
            thickness: 1.5,
            color: style.accent.withValues(alpha: 0.3),
          ),
        );
        children.add(SizedBox(height: 18 * s));
        height += 36 * s + 1.5;
      }

      final lines = <Widget>[];
      var innerHeight = 0.0;
      for (final line in block.lines) {
        if (line.text.isEmpty) continue;
        if (innerHeight > 0 && line.gapBefore > 0) {
          lines.add(SizedBox(height: line.gapBefore * s));
          innerHeight += line.gapBefore * s;
        }
        final textStyle = _styleFor(line.role, s);
        final shown = line.role == ShareLineRole.small
            ? localizeReference(line.text)
            : line.text;
        final lineDir = lineDirection(shown, dir);
        lines.add(
          Text(
            shown,
            textAlign: TextAlign.center,
            textDirection: lineDir,
            style: textStyle,
          ),
        );
        innerHeight += _textHeight(shown, textStyle, textWidth, lineDir);
      }

      if (block.panel) {
        children.add(
          Container(
            padding: EdgeInsets.all(pad),
            decoration: BoxDecoration(
              // A panel is deepened, never lifted, so the text keeps a darker
              // surface under it and the palette never gets brighter.
              color: Colors.black.withValues(alpha: style.isLight ? 0.045 : 0.22),
              borderRadius: BorderRadius.circular(18 * s),
              border: Border.all(
                color: style.accent.withValues(alpha: 0.22),
                width: _panelBorder,
              ),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: lines),
          ),
        );
        height += innerHeight + 2 * pad + 2 * _panelBorder;
      } else {
        children.add(
          Column(mainAxisSize: MainAxisSize.min, children: lines),
        );
        height += innerHeight;
      }
    }

    return (children: children, height: height);
  }

  @override
  Widget build(BuildContext context) {
    // Arabic is right to left; the English build of the same content is not,
    // and an RTL paragraph direction puts its closing punctuation on the wrong
    // end.
    final dir = isArabic ? TextDirection.rtl : TextDirection.ltr;

    // Widest rung that fits the slot wins. If none fits, the smallest rung is
    // kept and the FittedBox below shrinks it the rest of the way, so a passage
    // that is still too long gets smaller rather than clipped.
    var chosen = _build(ladder.last, dir);
    for (final s in ladder) {
      final candidate = _build(s, dir);
      chosen = candidate;
      if (candidate.height <= slot) break;
    }

    return Container(
      width: cardWidth,
      height: cardHeight,
      decoration: BoxDecoration(
        gradient: style.background,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: style.accent, width: 4),
      ),
      padding: const EdgeInsets.all(_inset),
      child: Column(
        children: [
          SizedBox(
            height: _header,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: style.accent, size: 22),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    localizeReference(header),
                    textAlign: TextAlign.center,
                    textDirection: lineDirection(header, dir),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: Aya.sansFamily,
                      color: style.accent,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.star, color: style.accent, size: 22),
              ],
            ),
          ),
          const SizedBox(height: _gap),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                // A short step does not sit in the middle of the slot with a
                // gap under it: the block spreads over the full height, so the
                // air is even above, between and below its parts. A block that
                // fills the slot is laid out from the top and never spread.
                child: SizedBox(
                  width: _inner,
                  height: chosen.height < slot ? slot : null,
                  child: Column(
                    mainAxisSize: chosen.height < slot
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    mainAxisAlignment: chosen.height < slot
                        ? MainAxisAlignment.spaceEvenly
                        : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: chosen.children,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: _gap),
          SizedBox(
            height: _footer,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.auto_awesome, color: style.accent, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Al Nada • الندى',
                  style: TextStyle(
                    fontFamily: Aya.sansFamily,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: style.subtitle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
