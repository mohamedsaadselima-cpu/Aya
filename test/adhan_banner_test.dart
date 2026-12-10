import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The adhan screen is drawn natively, so its look and its strings are guarded
/// at the source: the app's palette instead of a palette of its own, a band and
/// not a full-screen page, the wordmark in gold, the clock with two digits for
/// the minute and drawn left to right, and both buttons still wired to the
/// actions they had.
void main() {
  final String screen = File(
    'android/app/src/main/kotlin/com/quran/aya/AdhanLockscreenActivity.kt',
  ).readAsStringSync();

  test('it carries the app\'s tokens', () {
    for (final String token in <String>[
      '0xFF04150F', // Aya.ground
      '0xFF020F0A', // Aya.groundDeep
      '0xFF072019', // Aya.panelTop
      '0xFF0A2A20', // Aya.panelBottom
      '0xFFE3C08A', // Aya.gold
      '0xFFF8E6C2', // Aya.goldLight
      '0xFFC9A25F', // Aya.goldMid
      '0xFF8CA396', // Aya.textSecondary
      '0x29E3C08A', // Aya.hairline
    ]) {
      expect(
        screen,
        contains(token),
        reason: 'the screen must draw with the app\'s own $token',
      );
    }
  });

  test('none of the old palette is left behind', () {
    for (final String stale in <String>[
      '#0F172A',
      '#1E293B',
      '#1A233A',
      '#334155',
      '#F59E0B',
      '#DC2626',
      '#94A3B8',
      '#CBD5E1',
    ]) {
      expect(
        screen,
        isNot(contains(stale)),
        reason: '$stale belongs to the palette the screen used to wear',
      );
    }
  });

  test('it is a band, not a page', () {
    expect(
      screen,
      contains('/ 2.9f'),
      reason: 'the banner keeps its 2.9 to 1 proportion on every screen',
    );
    expect(screen, contains('GradientDrawable.OVAL'));
    expect(
      screen,
      contains('"ic_notification"'),
      reason: 'the app\'s own mark, in the medallion',
    );
  });

  test('the wordmark is gold, in the app\'s display face', () {
    expect(screen, contains('text = "الندى"'));
    final int at = screen.indexOf('text = "الندى"');
    final String block = screen.substring(at, at + 400);
    expect(block, contains('setTextColor(GOLD)'));
    expect(block, contains('typeface = amiri'));
    expect(screen, contains('Amiri-Bold.ttf'));
  });

  test('the clock keeps two digits for the minute and reads left to right', () {
    // "h:mm a": the minute is always two digits, so 5:05 and never 5:5.
    expect(screen, contains('SimpleDateFormat("h:mm a"'));
    expect(
      screen,
      contains('textDirection = View.TEXT_DIRECTION_LTR'),
      reason: 'in an Arabic line the number run is placed the other way, and '
          '٥:٠٥ comes out as ٠٥:٥',
    );
  });

  test('the strings are the ones it showed before', () {
    expect(screen, contains('"حان الآن موعد أذان \$prayerNameAr"'));
    expect(screen, contains('"حيَّ على الصلاة"'));
    expect(screen, contains('"إيقاف الأذان"'));
    expect(screen, contains('"فتح التطبيق"'));
  });

  test('the stop and open buttons still do what they did', () {
    expect(
      RegExp(r'AdhanBroadcastReceiver\.stop\(this@AdhanLockscreenActivity\)')
          .allMatches(screen)
          .length,
      2,
      reason: 'both buttons stop the adhan, as before',
    );
    expect(screen, contains('getLaunchIntentForPackage'));
    expect(screen, contains('setShowWhenLocked(true)'));
    expect(screen, contains('setTurnScreenOn(true)'));
  });
}
