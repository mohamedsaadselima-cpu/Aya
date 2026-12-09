import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// What sits inside the tasbih orbit: the count, and the goal it is counting
/// towards.
///
/// It lives here rather than inline in the screen so the golden test can render
/// the real thing. The golden used to draw an empty circle, which judged the
/// ring and nothing else: the number is the part a person actually reads, and a
/// ring with no count in it hides every problem the number can have, from a
/// clipped digit to a gradient that paints the glyph invisible.
class AyaTasbihCounter extends StatelessWidget {
  final int count;
  final int goal;

  const AyaTasbihCounter({super.key, required this.count, required this.goal});

  @override
  Widget build(BuildContext context) {
    final reached = goal > 0 && count >= goal;
    return Container(
      width: 210,
      height: 210,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Aya.gold.withValues(alpha: 0.10),
            Aya.gold.withValues(alpha: 0.02),
          ],
        ),
        border: Border.all(
          color: Aya.gold.withValues(alpha: 0.18),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The circle is a fixed 210 tall, so the number has to be able to
            // give height back: a long count or a large system font shrinks
            // inside it instead of overflowing it.
            Flexible(
              child: RepaintBoundary(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ShaderMask(
                    shaderCallback: (rect) =>
                        Aya.numberGradient.createShader(rect),
                    blendMode: BlendMode.srcIn,
                    child: Text(
                      AyaNum.of(count),
                      maxLines: 1,
                      softWrap: false,
                      style: Aya.tasbihCount,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                reached
                    ? ('تم بلوغ الهدف ${AyaNum.of(goal)}')
                    : '${'الهدف:'} ${AyaNum.of(goal)}',
                maxLines: 1,
                softWrap: false,
                style: Aya.caption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
