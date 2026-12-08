import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// A 1080×1920 share card.
///
/// The contract: the Arabic ayah is never truncated and never set below the
/// readable floor. The translation is the element that gives way — full size,
/// then a step down, then gone — and the ayah itself only starts to step down
/// once the translation has already left. Nothing is interpolated: every size
/// comes from a fixed ladder, so two ayat of the same length always land on the
/// same rung and no two shared cards look like strangers.
class ShareCard916 extends StatelessWidget {
  final String arabic;
  final String translation;
  final String surahName;
  final int ayahNumber;
  final bool showTranslation;
  final String chipLabel;

  /// Overrides the cartouche text. Used when the card carries something other
  /// than an ayah, such as a prayer-guide step.
  final String? cartoucheLabel;

  /// Replaces the ayah, divider and translation block. The frame, the star, the
  /// droplet and the «تطبيق الندى» footer stay exactly as they are, so a guide
  /// card and an ayah card look like the same card. The slot is a fixed box; the
  /// child is expected to scale itself down rather than overflow.
  final Widget? content;

  const ShareCard916({
    super.key,
    this.arabic = '',
    this.translation = '',
    this.surahName = '',
    this.ayahNumber = 0,
    this.showTranslation = true,
    this.chipLabel = 'اضغط للنسخ',
    this.cartoucheLabel,
    this.content,
  });

  static const double cardWidth = 1080;
  static const double cardHeight = 1920;

  static const double _inset = 44;
  static const double _ayahMeasure = 840;
  static const double _translationMeasure = 860;
  static const double _titleBlock = 132; // title + rule + air
  static const double _labelBlock = 92; // rule + gap + label
  static const double _chip = 56;
  static const double _footerGap = 96;
  static const double _footer = 132;
  static const double _minAir = 40;

  /// What the ayah and the translation together may occupy.
  static const double budget =
      cardHeight -
      2 * (_inset + _minAir) -
      _footerGap -
      _footer -
      (_titleBlock + _labelBlock + _chip);

  /// A short ayah is set larger than the working size, so a six-word card does
  /// not leave three quarters of the canvas empty.
  static const double shortAyahSize = 80;
  static const int shortAyahMaxLines = 2;

  /// (ayah size, translation size or null for none), widest rung first.
  static const List<(double, double?)> ladder = [
    (56, 30),
    (56, 26),
    (56, null),
    (50, null),
    (44, null),
    (38, null),
  ];

  static const double floorSize = 38;

  /// Height of the [content] slot: the card minus its insets, title block,
  /// star, label block and footer, with the same air as the ayah layout.
  static const double contentSlot = 1180;

  static TextStyle ayahStyle(double size) => TextStyle(
    fontFamily: 'Amiri',
    fontSize: size,
    height: 1.8,
    fontWeight: FontWeight.w700,
    color: Aya.textPrimary,
  );

  static TextStyle translationStyle(double size) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: size,
    height: 1.5,
    color: Aya.textSecondary,
  );

  static int _lineCount(String text, TextStyle style, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: maxWidth);
    return (painter.height / painter.preferredLineHeight).round();
  }

  static double _measureText(
    String text,
    TextStyle style,
    double maxWidth,
    double spacing, {
    bool rtl = true,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: maxWidth);
    final lines = (painter.height / painter.preferredLineHeight).round();
    return painter.height + (lines - 1).clamp(0, 999) * spacing;
  }

  /// The rung this ayah lands on, and its measured height.
  static ({double size, double? translationSize, double height}) resolve(
    String arabic,
    String translation, {
    bool showTranslation = true,
  }) {
    // Short ayat first: one size up, only while the ayah still fits in two
    // lines at that size.
    final shortLines = _lineCount(arabic, ayahStyle(shortAyahSize), _ayahMeasure);
    if (shortLines <= shortAyahMaxLines) {
      for (final translationSize in [30.0, 26.0]) {
        final total =
            _measureText(arabic, ayahStyle(shortAyahSize), _ayahMeasure, 12) +
            (showTranslation && translation.isNotEmpty
                ? 46 +
                      _measureText(
                        translation,
                        translationStyle(translationSize),
                        _translationMeasure,
                        10,
                        rtl: false,
                      )
                : 0);
        if (total <= budget) {
          return (
            size: shortAyahSize,
            translationSize: showTranslation ? translationSize : null,
            height: total,
          );
        }
      }
    }

    for (final (ayahSize, translationSize) in ladder) {
      final ayahHeight = _measureText(
        arabic,
        ayahStyle(ayahSize),
        _ayahMeasure,
        12,
      );
      var total = ayahHeight;
      if (showTranslation && translationSize != null && translation.isNotEmpty) {
        total += 46 + _measureText(
          translation,
          translationStyle(translationSize),
          _translationMeasure,
          10,
          rtl: false,
        );
      }
      if (total <= budget) {
        return (
          size: ayahSize,
          translationSize: showTranslation ? translationSize : null,
          height: total,
        );
      }
    }
    // Nothing fits: the floor, and the card will scroll in the share sheet
    // rather than cut the ayah.
    return (
      size: floorSize,
      translationSize: null,
      height: _measureText(arabic, ayahStyle(floorSize), _ayahMeasure, 12),
    );
  }

  /// «Say, "He is Allah, [who is] One,» — the trailing comma and the unclosed
  /// quote belong to the surah, not to the single ayah on this card.
  static String _trimSurahPunctuation(String text) {
    var out = text.trim();
    while (out.isNotEmpty && (out.endsWith(',') || out.endsWith(';'))) {
      out = out.substring(0, out.length - 1).trimRight();
    }
    if ('"'.allMatches(out).length.isOdd && out.endsWith('"')) {
      out = out.substring(0, out.length - 1).trimRight();
    }
    if (out.endsWith(',')) out = out.substring(0, out.length - 1).trimRight();
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final rung = content == null
        ? resolve(arabic, translation, showTranslation: showTranslation)
        : null;
    final body = content == null ? _trimSurahPunctuation(translation) : '';
    final keepTranslation =
        rung != null && rung.translationSize != null && body.isNotEmpty;

    return Container(
      width: cardWidth,
      height: cardHeight,
      color: Aya.groundDeep,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: Aya.topGlow),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: Aya.bottomGlow),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(_inset),
            child: CustomPaint(
              painter: _FramePainter(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 48),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // The footer is pinned to the bottom of the frame; the two
                    // spacers centre the ayah block in what is left, so a short
                    // ayah and Ayat al-Kursi both end with the credit in the
                    // same place.
                    const Spacer(),
                    _Cartouche(
                      label: cartoucheLabel ?? '$surahName · ${AyaNum.of(ayahNumber)}',
                    ),
                    const SizedBox(height: 34),
                    const _Octagram(),
                    const SizedBox(height: 40),
                    if (content != null)
                      SizedBox(
                        width: _ayahMeasure,
                        height: contentSlot,
                        child: content,
                      )
                    else ...[
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _ayahMeasure),
                        child: Text(
                          arabic,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: ayahStyle(rung!.size),
                        ),
                      ),
                      const SizedBox(height: 30),
                      const _FloralDivider(),
                      const SizedBox(height: 44),
                      if (keepTranslation) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: _translationMeasure),
                          child: Text(
                            body,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.ltr,
                            style: translationStyle(rung.translationSize!),
                          ),
                        ),
                        const SizedBox(height: 46),
                      ],
                    ],
                    const Spacer(),
                    const _Footer(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The eight-point star above the ayah: two squares, one turned 45°.
class _Octagram extends StatelessWidget {
  const _Octagram();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46,
      height: 46,
      child: CustomPaint(
        painter: _OctagramPainter(),
      ),
    );
  }
}

class _OctagramPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Aya.gold.withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final side = size.width / (1 + math.sqrt2);
    final c = size.center(Offset.zero);
    for (final turns in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(turns);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: side, height: side),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Droplet and «تطبيق الندى», centred.
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 40,
          height: 54,
          child: CustomPaint(painter: _DropletPainter()),
        ),
        const SizedBox(height: 26),
        Text(
          'تطبيق الندى',
          style: Aya.kufi(30, weight: 700, color: Aya.gold),
          textDirection: TextDirection.rtl,
        ),
      ],
    );
  }
}

class _DropletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = Aya.gold.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;
    final r = w / 2;
    final path = Path()
      ..moveTo(w / 2, 0)
      ..quadraticBezierTo(w / 2 - 5, h * 0.18, 0, h - r)
      ..arcToPoint(Offset(w, h - r), radius: Radius.circular(r), clockwise: false)
      ..quadraticBezierTo(w / 2 + 5, h * 0.18, w / 2, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The doubled gold hairline, with a bracket, two beads and a diamond turning
/// each corner. Corner work is what reads as made-rather-than-generated, and it
/// costs nothing but paths.
class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final outer = Rect.fromLTWH(0, 0, size.width, size.height);
    final inner = outer.deflate(13);

    canvas.drawRect(
      outer,
      Paint()
        ..color = Aya.gold.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawRect(
      inner,
      Paint()
        ..color = Aya.gold.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // The brackets sit exactly on the outer frame's four corners: the arms run
    // along the frame itself, so there is no third, implied rectangle for the
    // eye to try to close.
    final stroke = Paint()
      ..color = Aya.gold.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = Aya.gold.withValues(alpha: 0.8);

    const arm = 128.0;

    for (final (sx, sy) in [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]) {
      final corner = Offset(
        sx > 0 ? outer.left : outer.right,
        sy > 0 ? outer.top : outer.bottom,
      );
      final x = corner.dx + sx * 4;
      final y = corner.dy + sy * 4;

      canvas.drawPath(
        Path()
          ..moveTo(x, y + sy * arm)
          ..lineTo(x, y)
          ..lineTo(x + sx * arm, y),
        stroke,
      );
      canvas.drawCircle(Offset(x, y + sy * arm), 3.4, fill);
      canvas.drawCircle(Offset(x + sx * arm, y), 3.4, fill);

      canvas.save();
      canvas.translate(corner.dx, corner.dy);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 13, height: 13),
        stroke,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The surah title in a gold lozenge, doubled like the frame.
class _Cartouche extends StatelessWidget {
  const _Cartouche({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CartouchePainter(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 58, vertical: 16),
        child: Text(
          label,
          style: Aya.kufi(26, weight: 500, color: Aya.goldMid),
          textDirection: TextDirection.rtl,
        ),
      ),
    );
  }
}

class _CartouchePainter extends CustomPainter {
  static Path _lozenge(Rect r, double point) {
    final cy = r.center.dy;
    return Path()
      ..moveTo(r.left - point, cy)
      ..lineTo(r.left, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right + point, cy)
      ..lineTo(r.right, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const point = 17.0;
    final box = Rect.fromLTWH(point, 1, size.width - 2 * point, size.height - 2);
    canvas.drawPath(
      _lozenge(box, point),
      Paint()
        ..color = Aya.gold.withValues(alpha: 0.46)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
    final inner = box.deflate(6);
    canvas.drawPath(
      _lozenge(inner, point - 6),
      Paint()
        ..color = Aya.gold.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A small quatrefoil on a tapering rule: the reference's floral divider, cut
/// down to something that sits between an ayah and its translation without
/// shouting.
class _FloralDivider extends StatelessWidget {
  const _FloralDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 420,
      height: 34,
      child: CustomPaint(painter: _FloralDividerPainter()),
    );
  }
}

class _FloralDividerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final cx = size.width / 2;

    final line = Paint()
      ..color = Aya.gold.withValues(alpha: 0.2)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx + 34, cy), Offset(size.width - 12, cy), line);
    canvas.drawLine(Offset(cx - 34, cy), Offset(12, cy), line);

    final petal = Paint()
      ..color = Aya.gold.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2 + math.pi / 4;
      canvas.drawCircle(
        Offset(cx + 7.5 * math.cos(a), cy + 7.5 * math.sin(a)),
        7.5,
        petal,
      );
    }
    canvas.drawCircle(
      Offset(cx, cy),
      2.4,
      Paint()..color = Aya.gold.withValues(alpha: 0.5),
    );

    for (final x in [12.0, size.width - 12]) {
      canvas.save();
      canvas.translate(x, cy);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 7, height: 7),
        petal,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
