import 'package:flutter/material.dart';

import '../theme.dart';

/// Stylised side view of a sedan, used as the photo-slot placeholder and the
/// small booking thumbnail. Drawn so it needs no image assets.
class CarArt extends StatelessWidget {
  const CarArt({super.key, this.color = const Color(0xFF2C5A41), this.zoom = 1.0});

  final Color color;

  /// >1 crops into the car so a tall, narrow slot still reads as a car photo.
  final double zoom;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      return CustomPaint(
        size: Size(box.maxWidth, box.maxHeight),
        painter: _CarPainter(color, zoom),
      );
    });
  }
}

class _CarPainter extends CustomPainter {
  _CarPainter(this.base, this.zoom);
  final Color base;
  final double zoom;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    // Work in a 300x120 design space scaled to the available box.
    final fit = (w / 300) < (h / 120) ? (w / 300) : (h / 120);
    final s = fit * zoom;
    canvas.save();
    canvas.translate((w - 300 * s) / 2, (h - 120 * s) / 2);
    canvas.scale(s);

    final body = Path()
      ..moveTo(18, 88)
      ..lineTo(10, 74)
      ..quadraticBezierTo(8, 64, 20, 60)
      ..lineTo(66, 56)
      ..lineTo(96, 34)
      ..quadraticBezierTo(104, 28, 118, 28)
      ..lineTo(178, 28)
      ..quadraticBezierTo(196, 28, 208, 40)
      ..lineTo(236, 56)
      ..lineTo(272, 60)
      ..quadraticBezierTo(288, 63, 290, 74)
      ..lineTo(286, 88)
      ..quadraticBezierTo(286, 94, 278, 94)
      ..lineTo(26, 94)
      ..quadraticBezierTo(18, 94, 18, 88)
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          base.withValues(alpha: 0.95),
          base.withValues(alpha: 0.55),
        ],
      ).createShader(const Rect.fromLTWH(0, 20, 300, 80));
    canvas.drawPath(body, paint);

    // Window band
    final glass = Path()
      ..moveTo(104, 36)
      ..lineTo(172, 36)
      ..quadraticBezierTo(186, 36, 196, 46)
      ..lineTo(214, 54)
      ..lineTo(100, 54)
      ..close();
    canvas.drawPath(glass, Paint()..color = const Color(0xFF07160F).withValues(alpha: 0.85));

    // Body highlight
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = base.withValues(alpha: 0.85),
    );

    // Wheels
    for (final cx in [78.0, 226.0]) {
      canvas.drawCircle(Offset(cx, 92), 22, Paint()..color = const Color(0xFF04120C));
      canvas.drawCircle(
        Offset(cx, 92),
        22,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = base.withValues(alpha: 0.7),
      );
      canvas.drawCircle(
        Offset(cx, 92),
        9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFF16301F),
      );
    }

    // Headlight glint
    canvas.drawCircle(Offset(288, 70), 3, Paint()..color = C.gold.withValues(alpha: 0.8));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CarPainter old) => old.base != base || old.zoom != zoom;
}

/// Small rounded car thumbnail used in the status and dashboard cards.
class CarThumb extends StatelessWidget {
  const CarThumb({super.key, this.size = 56, this.radius = 14});
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: C.goldSoft, width: 1),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C2A1C), Color(0xFF06170F)],
        ),
      ),
      padding: EdgeInsets.all(size * 0.12),
      child: const CarArt(),
    );
  }
}
