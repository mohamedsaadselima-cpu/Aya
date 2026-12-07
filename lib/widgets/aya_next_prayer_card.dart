import 'dart:ui' show FontFeature, FontVariation;

import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// The dusk skyline drawn inside the next-prayer hero card.
///
/// Pure geometry on a fixed canvas: no images, no animation, and the painter
/// never asks for a repaint once the colour is known.
class AyaSkyline extends StatelessWidget {
  const AyaSkyline({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child: CustomPaint(painter: _SkylinePainter()),
    );
  }
}

class _SkylinePainter extends CustomPainter {
  const _SkylinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    // Stars: fixed positions so nothing flickers between frames.
    final starPaint = Paint()
      ..color = Aya.goldLight.withValues(alpha: 0.55);
    const stars = <Offset>[
      Offset(0.09, 0.13),
      Offset(0.17, 0.24),
      Offset(0.31, 0.10),
      Offset(0.46, 0.20),
      Offset(0.58, 0.12),
      Offset(0.72, 0.22),
      Offset(0.83, 0.09),
      Offset(0.91, 0.18),
      Offset(0.66, 0.31),
      Offset(0.24, 0.34),
    ];
    for (final s in stars) {
      canvas.drawCircle(Offset(s.dx * w, s.dy * h), 1.1, starPaint);
    }

    final fill = Paint()
      ..color = const Color(0xF2071A12)
      ..style = PaintingStyle.fill;

    final path = Path();
    final base = h;

    // Building blocks, drawn from the left edge to the right edge.
    const blocks = <List<double>>[
      [0.00, 0.10, 0.74],
      [0.10, 0.17, 0.66],
      [0.17, 0.29, 0.72],
      [0.29, 0.40, 0.76],
      [0.60, 0.71, 0.75],
      [0.71, 0.82, 0.68],
      [0.82, 0.90, 0.73],
      [0.90, 1.00, 0.77],
    ];
    for (final b in blocks) {
      path.addRect(Rect.fromLTRB(b[0] * w, b[2] * h, b[1] * w, base));
    }

    // The main mosque body.
    path.addRect(Rect.fromLTRB(0.40 * w, 0.70 * h, 0.60 * w, base));

    // Its dome.
    final domeCentre = Offset(0.50 * w, 0.70 * h);
    path.addOval(
      Rect.fromCircle(center: domeCentre, radius: 0.105 * w),
    );
    path.addRect(
      Rect.fromLTRB(
        0.395 * w,
        0.70 * h,
        0.605 * w,
        base,
      ),
    );
    // Dome finial.
    path.addRect(
      Rect.fromLTRB(0.497 * w, 0.56 * h, 0.503 * w, 0.60 * h),
    );

    // Two minarets flanking the mosque.
    for (final x in const [0.375, 0.615]) {
      path.addRect(
        Rect.fromLTRB((x - 0.008) * w, 0.46 * h, (x + 0.008) * w, base),
      );
      path.addOval(
        Rect.fromCircle(center: Offset(x * w, 0.46 * h), radius: 0.011 * w),
      );
      // The balcony ring.
      path.addRect(
        Rect.fromLTRB((x - 0.016) * w, 0.53 * h, (x + 0.016) * w, 0.545 * h),
      );
    }

    canvas.drawPath(path, fill);
  }

  @override
  bool shouldRepaint(covariant _SkylinePainter oldDelegate) => false;
}

/// The hero card: next prayer, its time, the live countdown, and today's five
/// times in one strip.
class AyaNextPrayerCard extends StatelessWidget {
  final String prayerName;
  final String prayerTime;
  final String dateLabel;
  final ValueListenable<Duration> countdown;
  final List<AyaPrayerSlot> slots;
  final int activeIndex;
  final VoidCallback? onTap;

  const AyaNextPrayerCard({
    super.key,
    required this.prayerName,
    required this.prayerTime,
    required this.dateLabel,
    required this.countdown,
    required this.slots,
    required this.activeIndex,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Aya.radiusHero),
        border: Border.all(color: Aya.hairline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: Aya.panelGradient),
        child: Stack(
          children: [
            // The dusk glow behind the skyline.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, 1.15),
                      radius: 1.1,
                      colors: [
                        Aya.groundGlow.withValues(alpha: 0.55),
                        Aya.groundGlow.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    heightFactor: 0.72,
                    widthFactor: 1,
                    child: const AyaSkyline(),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: Aya.gold,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      AyaEyebrow(
                        TranslationServiceLabels.nextPrayer,
                      ),
                      const Spacer(),
                      Text(
                        dateLabel,
                        style: Aya.sans(
                          10,
                          weight: 400,
                          color: Aya.textSecondary,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          prayerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Aya.heroName,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          prayerTime,
                          style: Aya.sans(
                            13,
                            weight: 500,
                            color: Aya.goldLight,
                            tabular: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          TranslationServiceLabels.remaining,
                          style: Aya.sans(
                            9.5,
                            weight: 400,
                            color: Aya.textSecondary,
                          ),
                        ),
                        RepaintBoundary(
                          child: ValueListenableBuilder<Duration>(
                            valueListenable: countdown,
                            builder: (context, value, _) {
                              return ShaderMask(
                                shaderCallback: (rect) =>
                                    Aya.numberGradient.createShader(rect),
                                blendMode: BlendMode.srcIn,
                                child: Text(
                                  _format(value),
                                  style: Aya.countdown,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _strip(),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Aya.radiusHero),
        child: card,
      ),
    );
  }

  Widget _strip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: Aya.cardFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Aya.hairline, width: 1),
      ),
      child: Row(
        children: [
          for (var i = 0; i < slots.length; i++)
            Expanded(
              child: _slot(slots[i], i == activeIndex),
            ),
        ],
      ),
    );
  }

  Widget _slot(AyaPrayerSlot slot, bool active) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: active ? Aya.gold.withValues(alpha: 0.09) : null,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: active ? Aya.gold.withValues(alpha: 0.45) : Colors.transparent,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            slot.icon,
            size: 14,
            color: active ? Aya.gold : Aya.textTertiary,
          ),
          const SizedBox(height: 4),
          Text(
            slot.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Aya.sans(
              9,
              weight: 400,
              color: active ? Aya.goldLight : Aya.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            slot.time,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Aya.sans(
              11,
              weight: 500,
              color: active ? Aya.gold : Aya.textPrimary,
              tabular: true,
            ),
          ),
        ],
      ),
    );
  }

  static String _format(Duration d) {
    final total = d.isNegative ? Duration.zero : d;
    final hours = total.inHours;
    final minutes = total.inMinutes.remainder(60);
    final seconds = total.inSeconds.remainder(60);
    if (hours > 0) {
      return '${AyaNum.pad2(hours)}:${AyaNum.pad2(minutes)}:${AyaNum.pad2(seconds)}';
    }
    return '${AyaNum.pad2(minutes)}:${AyaNum.pad2(seconds)}';
  }
}

/// One prayer in the hero strip.
class AyaPrayerSlot {
  final String label;
  final String time;
  final IconData icon;

  const AyaPrayerSlot({
    required this.label,
    required this.time,
    required this.icon,
  });
}

/// The three labels the hero needs, kept here so the widget has no service
/// dependency.
class TranslationServiceLabels {
  TranslationServiceLabels._();

  static const String nextPrayer = 'الصلاة القادمة';
  static const String remaining = 'باقي';
}
