import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// The tasbih orbit: a dotted gold ring, a few glowing beads, and the count
/// widget in the middle.
///
/// The ring and the beads are one CustomPainter that answers `false` to
/// `shouldRepaint`, wrapped in a RepaintBoundary, so tapping the circle only
/// rebuilds the count text in [center]. Nothing here repaints per frame.
class AyaTasbihOrbit extends StatelessWidget {
  final double size;
  final Widget center;

  const AyaTasbihOrbit({super.key, required this.size, required this.center});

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
              painter: const _OrbitPainter(),
            ),
          ),
          center,
        ],
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter();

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

    // The beads: a soft halo and a bright core, on the dotted orbit.
    const beads = 12;
    for (var i = 0; i < beads; i++) {
      final angle = (i / beads) * 2 * math.pi - math.pi / 2;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius * 0.94);
      final haloRect = Rect.fromCircle(center: point, radius: 7);
      canvas.drawCircle(
        point,
        7,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Aya.goldLight.withValues(alpha: 0.45),
              Aya.gold.withValues(alpha: 0.0),
            ],
          ).createShader(haloRect),
      );
      canvas.drawCircle(point, 2.6, Paint()..color = Aya.goldLight);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) => false;
}
