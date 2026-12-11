import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// The card the digital tasbih shares: the dhikr, the count the reader has
/// reached, and the app's name at the foot of it.
///
/// It is drawn at the app's own ground and gold, in the app's own faces, and it
/// carries no name but the app's. It is laid out at thumbnail size on purpose:
/// it is seen small in a chat before anyone taps it, so the count is the
/// biggest thing on it and everything else is quiet.
class TasbihShareCard extends StatelessWidget {
  /// The dhikr as the screen names it, e.g. «سبحان الله».
  final String dhikrLabel;
  final int count;

  /// The width and height the card is laid out at, before the capture scales it.
  static const double side = 360;

  const TasbihShareCard({
    super.key,
    required this.dhikrLabel,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    // The card is a picture, not a page: it keeps its own type scale so a
    // reader who has enlarged the app's text still gets a card that fits.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Container(
        width: side,
        height: side,
        decoration: BoxDecoration(
          color: Aya.ground,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Aya.goldDim, width: 1.5),
        ),
        padding: const EdgeInsets.fromLTRB(28, 34, 28, 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              children: [
                Text(
                  dhikrLabel,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Aya.kufi(26, weight: 700, color: Aya.gold),
                ),
                const SizedBox(height: 10),
                Container(width: 44, height: 1.5, color: Aya.hairline),
              ],
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: Aya.kufi(
                    96,
                    weight: 700,
                    color: Aya.goldMid,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                Text('مرة', style: Aya.sans(14, color: Aya.textSecondary)),
              ],
            ),
            Column(
              children: [
                Container(height: 1, color: Aya.hairline),
                const SizedBox(height: 12),
                Text(
                  'تطبيق الندى',
                  style: Aya.kufi(14, weight: 600, color: Aya.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
