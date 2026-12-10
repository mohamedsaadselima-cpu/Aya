import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

/// One gold in the shade, and the same app icon on every notification the
/// prayer path posts: the adhan notice, the copy the playback service re-posts,
/// and the dhikr reminder. The gold is also checked against the ground it will
/// be seen on, so "the app's gold" is a measurement and not an eye.
void main() {
  final String receiver = File(
    'android/app/src/main/kotlin/com/quran/aya/AdhanBroadcastReceiver.kt',
  ).readAsStringSync();
  final String service = File(
    'android/app/src/main/kotlin/com/quran/aya/AdhanPlaybackService.kt',
  ).readAsStringSync();
  final String notifications = File(
    'lib/services/notification_service.dart',
  ).readAsStringSync();

  test('the adhan notification carries the app\'s gold and the app icon', () {
    // One gold per theme: the dark theme keeps the pale gold the app was built
    // in, the cream theme takes the deep gold its palette uses.
    expect(
      receiver,
      contains('if (adhanThemeIsCream(context)) 0xFF8F6425.toInt() '
          'else 0xFFE3C08A.toInt()'),
      reason: 'Aya.gold and Aya.gold in cream, not a colour of its own',
    );
    expect(receiver, contains('.setColor(adhanNotificationColor(context))'));
    expect(receiver, contains('.setLargeIcon(largeIcon)'));
    expect(receiver, contains('"ic_notification_large"'));
  });

  test('the copy the playback service re-posts keeps that colour', () {
    expect(
      service,
      contains('.setColor(if (adhanThemeIsCream(this)) 0xFF8F6425.toInt() '
          'else 0xFFE3C08A.toInt())'),
      reason: 'the notification must not change colour when the service '
          'takes it over for the length of the adhan',
    );
    expect(service, contains('.setLargeIcon(largeIcon)'));
    expect(service, contains('"ic_notification_large"'));
  });

  test('the cream gold is readable on a light shade', () {
    // WCAG relative luminance, on white: the lightest surface a notification
    // shade can be.
    double channel(int value) {
      final double s = value / 255.0;
      return s <= 0.03928
          ? s / 12.92
          : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
    }

    double luminance(int argb) {
      final int r = (argb >> 16) & 0xFF;
      final int g = (argb >> 8) & 0xFF;
      final int b = argb & 0xFF;
      return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b);
    }

    final double dark = luminance(0xFF8F6425);
    expect(
      (1.05) / (dark + 0.05),
      greaterThanOrEqualTo(4.5),
      reason: 'AA for the cream theme gold on a white shade',
    );
  });

  test('the dhikr notification uses the same gold and the same icon', () {
    final int dhikr = notifications.indexOf("'dhikr_reminders_channel_id'");
    expect(dhikr, greaterThan(0));
    final String block = notifications.substring(dhikr, dhikr + 1400);
    expect(
      block,
      contains('color: Aya.gold,'),
      reason: 'one gold in the shade, not two',
    );
    expect(block, contains('largeIcon'));
    expect(block, contains('ic_notification_large'));
  });

  test('the gold is readable on the ground it is seen against', () {
    // WCAG relative luminance.
    double channel(int value) {
      final double s = value / 255.0;
      return s <= 0.03928
          ? s / 12.92
          : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
    }

    double luminance(int argb) {
      final int r = (argb >> 16) & 0xFF;
      final int g = (argb >> 8) & 0xFF;
      final int b = argb & 0xFF;
      return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b);
    }

    double contrast(int a, int b) {
      final double la = luminance(a);
      final double lb = luminance(b);
      final double hi = math.max(la, lb);
      final double lo = math.min(la, lb);
      return (hi + 0.05) / (lo + 0.05);
    }

    int over(int foreground, double alpha, int background) {
      int mix(int shift) {
        final int f = (foreground >> shift) & 0xFF;
        final int b = (background >> shift) & 0xFF;
        return (f * alpha + b * (1 - alpha)).round();
      }

      return 0xFF000000 | (mix(16) << 16) | (mix(8) << 8) | mix(0);
    }

    // The brightest surface the app's gold can sit on: the top glow at its
    // centre, Aya.groundGlow at 0x8C alpha over Aya.ground.
    final int brightest = over(0xFF1F5F46, 0x8C / 255.0, 0xFF04150F);
    expect(
      contrast(0xFFE3C08A, brightest),
      greaterThanOrEqualTo(4.5),
      reason: 'AA for gold on the brightest part of the glow',
    );
    expect(
      contrast(0xFFF8E6C2, brightest),
      greaterThanOrEqualTo(7.0),
      reason: 'AAA for the lighter gold used for names',
    );
    expect(
      contrast(0xFFE3C08A, 0xFF04150F),
      greaterThanOrEqualTo(7.0),
      reason: 'AAA for gold on the plain ground',
    );
  });
}
