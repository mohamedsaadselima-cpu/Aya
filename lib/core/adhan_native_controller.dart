import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AdhanNativeController {
  AdhanNativeController._();
  static final AdhanNativeController instance = AdhanNativeController._();

  final MethodChannel _channel = const MethodChannel('com.adhan.app/alarm');

  /// Returns true only when the alarm is armed as an exact alarm. False means
  /// Android armed it with the inexact fallback, or nothing was armed at all,
  /// so the caller can tell the user the adhan may be late.
  Future<bool> schedulePrayerAlarm({
    required int id,
    required DateTime time,
    required String mp3ResName,
    required String prayerName,
    bool enableVibration = true,
    bool soundTest = false,
  }) async {
    try {
      final bool? exact = await _channel.invokeMethod<bool>(
        'scheduleExactAlarm',
        {
          'id': id,
          'timestamp': time.millisecondsSinceEpoch,
          'mp3ResName': mp3ResName,
          'prayerName': prayerName,
          'enableVibration': enableVibration,
          // The settings screen's test plays the reciter it shows. Without
          // this the alarm inherits the prayer's own mode, and a prayer set to
          // "beep" makes the test play the short reminder voice instead of the
          // adhan the user is trying to hear.
          'soundTest': soundTest,
        },
      );
      return exact ?? false;
    } on PlatformException catch (e) {
      debugPrint("Failed to schedule native alarm: '${e.message}'.");
      return false;
    }
  }

  /// Same contract as [schedulePrayerAlarm]: true means exact.
  Future<bool> schedulePreAdhanAlarm({
    required int id,
    required DateTime time,
    required String prayerName,
    required int minutesBefore,
    String alertMode = 'vibrate',
  }) async {
    try {
      final bool? exact = await _channel.invokeMethod<bool>(
        'schedulePreAdhanAlarm',
        {
          'id': id,
          'timestamp': time.millisecondsSinceEpoch,
          'prayerName': prayerName,
          'minutesBefore': minutesBefore,
          'alertMode': alertMode,
        },
      );
      return exact ?? false;
    } on PlatformException catch (e) {
      debugPrint("Failed to schedule pre-adhan native alarm: '${e.message}'.");
      return false;
    }
  }

  Future<bool> cancelAlarm({required int id}) async {
    try {
      await _channel.invokeMethod('cancelAlarm', {'id': id});
      return true;
    } on PlatformException catch (e) {
      debugPrint("Failed to cancel native alarm: '${e.message}'.");
      return false;
    }
  }

  Future<bool> cancelAllAlarms() async {
    try {
      await _channel.invokeMethod('cancelAllAlarms');
      return true;
    } on PlatformException catch (e) {
      debugPrint("Failed to cancel all native alarms: '${e.message}'.");
      return false;
    }
  }

  Future<List<Map<dynamic, dynamic>>> getScheduledAlarms() async {
    try {
      final List<dynamic>? res = await _channel.invokeListMethod('getScheduledAlarms');
      if (res != null) {
        return res.cast<Map<dynamic, dynamic>>();
      }
    } on PlatformException catch (e) {
      debugPrint("Failed to get scheduled alarms: '${e.message}'.");
    }
    return [];
  }

  /// What Android itself reports about this app's alarms. [nextAlarmClock] is
  /// 0 when the system holds no alarm clock for the app, which is how a
  /// dropped schedule shows up.
  Future<Map<String, dynamic>> getAlarmManagerState() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getAlarmManagerState',
      );
      if (res != null) return res;
    } on PlatformException catch (e) {
      debugPrint("Failed to read AlarmManager state: '${e.message}'.");
    }
    return <String, dynamic>{};
  }

  Future<bool> requestOemAutostart() async {
    try {
      await _channel.invokeMethod('openOemAutoStartSettings');
      return true;
    } on PlatformException catch (e) {
      debugPrint("Failed to open OEM autostart settings: '${e.message}'.");
      return false;
    }
  }
}
