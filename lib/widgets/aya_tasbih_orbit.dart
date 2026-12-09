import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// The tasbih orbit: a dotted gold ring, one bead per repetition, and the count
/// widget in the middle.
///
/// The beads are the goal, not decoration: a fixed dozen of them sat on a ring
/// whose goal is 33 and read as progress while meaning nothing. Each bead
/// lights as the count passes it, and its size comes from the spacing the goal
/// leaves, so a goal of 100 is still a readable dotted ring.
///
/// The ring and the beads are one CustomPainter wrapped in a RepaintBoundary.
/// It repaints when the count or the goal changes, which is once per tap, not
/// per frame.
class AyaTasbihOrbit extends StatelessWidget {
  final double size;
  final Widget center;
  final int count;
  final int goal;

  const AyaTasbihOrbit({
    super.key,
    required this.size,
    required this.center,
    this.count = 0,
    this.goal = 0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              size: Size.square(size),
              isComplex: true,
              willChange: false,
              painter: _OrbitPainter(count: count, goal: goal),
            ),
          ),
          center,
        ],
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter({required this.count, required this.goal});

  final int count;
  final int goal;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    if (radius <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);

    // The dotted orbit.
    final dotPaint = Paint()..color = Aya.gold.withValues(alpha: 0.30);
    const dots = 96;
    for (var i = 0; i < dots; i++) {
      final angle = (i / dots) * 2 * math.pi;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius * 0.94);
      canvas.drawCircle(point, 1.0, dotPaint);
    }

    // Two faint rings inside it.
    final outerRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Aya.gold.withValues(alpha: 0.12);
    canvas.drawCircle(center, radius * 0.80, outerRing);

    final innerRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Aya.gold.withValues(alpha: 0.08);
    canvas.drawCircle(center, radius * 0.62, innerRing);

    // The beads: one per repetition, lit as the count passes them, with a soft
    // halo on the lit ones. The core shrinks as the goal grows so a hundred of
    // them stay separate dots instead of one gold smear.
    if (goal <= 0) return;
    final orbit = radius * 0.94;
    final spacing = (2 * math.pi * orbit) / goal;
    final core = (spacing * 0.30).clamp(0.9, 2.6).toDouble();
    final halo = core * 2.7;
    final lit = count < 0 ? 0 : (count > goal ? goal : count);
    for (var i = 0; i < goal; i++) {
      final angle = (i / goal) * 2 * math.pi - math.pi / 2;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * orbit;
      final isLit = i < lit;
      if (isLit) {
        final haloRect = Rect.fromCircle(center: point, radius: halo);
        canvas.drawCircle(
          point,
          halo,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Aya.goldLight.withValues(alpha: 0.45),
                Aya.gold.withValues(alpha: 0.0),
              ],
            ).createShader(haloRect),
        );
      }
      canvas.drawCircle(
        point,
        core,
        Paint()
          ..color =
              isLit ? Aya.goldLight : Aya.gold.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      oldDelegate.count != count || oldDelegate.goal != goal;
}
