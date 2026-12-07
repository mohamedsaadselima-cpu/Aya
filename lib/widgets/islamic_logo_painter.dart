import 'dart:math';
import 'package:flutter/material.dart';

/// The Al Nada mark: a pointed mihrab arch with a crescent inside it.
/// The arch keeps its own aspect ratio, so it is fitted and centred inside
/// whatever box it is given instead of being stretched.
class IslamicLogoPainter extends CustomPainter {
  final double animationValue; // 0.0 to 1.0
  final Color color;

  IslamicLogoPainter({required this.animationValue, required this.color});

  static const double _aspect = 0.529; // arch width / arch height
  static const double _spring = 0.445; // spring line, fraction of the height

  @override
  void paint(Canvas canvas, Size size) {
    final archW = min(size.width, size.height * _aspect);
    final archH = archW / _aspect;
    final left = (size.width - archW) / 2;
    final top = (size.height - archH) / 2;
    final cx = left + archW / 2;
    final hw = archW / 2;
    final yt = top;
    final yb = top + archH;
    final ys = yt + archH * _spring;
    final pulse = 0.5 + 0.5 * sin(animationValue * 2 * pi);

    // Soft glow behind the arch
    canvas.drawRect(
      Rect.fromLTWH(left, top, archW, archH),
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.10 + 0.06 * pulse),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(cx, yt + archH * 0.45),
            radius: archW * 0.9,
          ),
        ),
    );

    // Arch frame
    final frameWidth = max(1.1, archW * 0.018);
    canvas.drawPath(
      _archPath(cx, hw, ys, yt, yb),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameWidth
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      _archPath(cx, hw * 0.955, ys - archH * 0.004, yt + archH * 0.016, yb),
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(0.7, archW * 0.005),
    );

    // Base line and its thin shadow line
    canvas.drawLine(
      Offset(cx - hw - archW * 0.07, yb),
      Offset(cx + hw + archW * 0.07, yb),
      Paint()
        ..color = color
        ..strokeWidth = frameWidth,
    );
    canvas.drawLine(
      Offset(cx - hw - archW * 0.12, yb + archH * 0.012),
      Offset(cx + hw + archW * 0.12, yb + archH * 0.012),
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..strokeWidth = max(0.7, archW * 0.005),
    );

    // Finial dot above the point of the arch
    canvas.drawCircle(
      Offset(cx, yt - archH * 0.024),
      archW * 0.014,
      Paint()..color = color,
    );

    // Crescent, ink centred inside the arch
    final rc = archW * 0.176;
    final cc = Offset(cx, yt + archH * 0.245);
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: cc, radius: rc)),
      Path()
        ..addOval(
          Rect.fromCircle(
            center: Offset(cc.dx + rc * 0.30, cc.dy - rc * 0.06),
            radius: rc * 0.88,
          ),
        ),
    );
    final ink = crescent.getBounds();
    canvas.drawPath(
      crescent.shift(Offset(cc.dx - ink.center.dx, cc.dy - ink.center.dy)),
      Paint()..color = color,
    );
  }

  /// Two-centred pointed arch: straight sides up to the spring line, then two
  /// circular arcs of the same radius meeting at the apex.
  Path _archPath(double cx, double hw, double ys, double yt, double yb) {
    final h = ys - yt;
    final d = h * h > hw * hw ? (h * h - hw * hw) / (2 * hw) : 0.0;
    final r = d + hw;
    const start = pi;
    var end = atan2(yt - ys, -d);
    if (end < 0) end += 2 * pi;

    const steps = 48;
    final path = Path()..moveTo(cx - hw, yb);
    path.lineTo(cx - hw, ys);
    for (var i = 1; i <= steps; i++) {
      final a = start + (end - start) * i / steps;
      path.lineTo(cx + d + r * cos(a), ys + r * sin(a));
    }
    for (var i = steps - 1; i >= 0; i--) {
      final a = start + (end - start) * i / steps;
      path.lineTo(2 * cx - (cx + d + r * cos(a)), ys + r * sin(a));
    }
    path.lineTo(cx + hw, yb);
    return path;
  }

  @override
  bool shouldRepaint(covariant IslamicLogoPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color;
  }
}
