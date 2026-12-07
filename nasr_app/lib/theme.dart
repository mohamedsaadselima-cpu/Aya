import 'package:flutter/material.dart';

/// Palette and type scale taken from the approved mockups.
class C {
  static const ground = Color(0xFF04150F);
  static const sheet = Color(0xFF071B13);
  static const gold = Color(0xFFE3C08A);
  static const goldSoft = Color(0x29E3C08A); // rgba(227,192,138,0.16)
  static const goldFaint = Color(0x14E3C08A); // 8%
  static const card = Color(0x09FFFFFF); // 3.5% white
  static const cardSoft = Color(0x06FFFFFF);
  static const text = Color(0xFFF1EBDD);
  static const muted = Color(0xFF8CA396);
  static const dim = Color(0xFF5E7268);
  static const onGold = Color(0xFF04150F);
}

class R {
  static const r26 = 26.0;
  static const r19 = 19.0;
  static const r17 = 17.0;
  static const r12 = 12.0;
}

const String kFont = 'Almarai';

TextStyle tStyle({
  double size = 13,
  FontWeight weight = FontWeight.w400,
  Color color = C.text,
  double? height,
  double? spacing,
}) =>
    TextStyle(
      fontFamily: kFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

TextStyle get tTitle => tStyle(size: 34, weight: FontWeight.w800, height: 1.25);
TextStyle get tScreen => tStyle(size: 27, weight: FontWeight.w800, height: 1.25);
TextStyle get tCard => tStyle(size: 16.5, weight: FontWeight.w700, height: 1.35);
TextStyle get tBody => tStyle(size: 13.5, height: 1.6);
TextStyle get tSmall => tStyle(size: 12.5, height: 1.5, color: C.muted);
TextStyle get tTiny => tStyle(size: 11.5, height: 1.45, color: C.muted);
TextStyle get tCta => tStyle(size: 17, weight: FontWeight.w700);

const EdgeInsets pagePad = EdgeInsets.symmetric(horizontal: 18);

/// Card surface: 3.5% white with a 1px gold hairline, no shadow.
class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.radius = R.r26,
    this.padding = const EdgeInsets.all(16),
    this.color = C.card,
    this.border = true,
    this.width,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color color;
  final bool border;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: border ? Border.all(color: C.goldSoft, width: 1) : null,
      ),
      child: child,
    );
  }
}

class Hairline extends StatelessWidget {
  const Hairline({super.key, this.color = C.goldSoft, this.height = 1});
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => Container(height: height, color: color);
}

/// Icon inside a rounded gold-hairline square, as used on the service cards.
class IconChip extends StatelessWidget {
  const IconChip({super.key, required this.icon, this.size = 36, this.radius = R.r12, this.iconSize = 18});
  final IconData icon;
  final double size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: C.goldFaint,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: C.goldSoft, width: 1),
      ),
      child: Icon(icon, size: iconSize, color: C.gold),
    );
  }
}

class GoldButton extends StatelessWidget {
  const GoldButton({super.key, required this.label, this.onTap, this.height = 56});
  final String label;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: C.gold,
          borderRadius: BorderRadius.circular(R.r17),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(R.r17),
          child: InkWell(
            borderRadius: BorderRadius.circular(R.r17),
            onTap: onTap,
            child: Center(child: Text(label, style: tCta.copyWith(color: C.onGold))),
          ),
        ),
      ),
    );
  }
}

class OutlineButton2 extends StatelessWidget {
  const OutlineButton2({super.key, required this.label, this.onTap, this.height = 52, this.icon});
  final String label;
  final VoidCallback? onTap;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(R.r17),
          border: Border.all(color: C.goldSoft, width: 1),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(R.r17),
          child: InkWell(
            borderRadius: BorderRadius.circular(R.r17),
            onTap: onTap,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, size: 17, color: C.text), const SizedBox(width: 8)],
                  Text(label, style: tStyle(size: 15, weight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small pill used for tags such as "٤ أوقات فاضية" or "محجوز".
class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.color = C.muted, this.border = C.goldSoft});
  final String label;
  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(R.r12),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(label, style: tStyle(size: 11.5, color: color, weight: FontWeight.w700)),
    );
  }
}

/// Thin three-segment step bar (right to left).
class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.current, this.total = 3});
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(total, (i) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: i == total - 1 ? 0 : 4),
            child: Container(
              height: 2,
              color: i < current ? C.gold : C.goldSoft,
            ),
          ),
        );
      }),
    );
  }
}

/// Bottom action area with the ground colour behind it, matching the mockups.
class BottomCta extends StatelessWidget {
  const BottomCta({super.key, required this.child, this.extra});
  final Widget child;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 8,
        bottom: 12 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (extra != null) ...[extra!, const SizedBox(height: 10)],
          child,
        ],
      ),
    );
  }
}
