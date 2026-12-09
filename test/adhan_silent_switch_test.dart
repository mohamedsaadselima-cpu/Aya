import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin,
        FlutterLocalNotificationsPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:aya_app/services/notification_service.dart';
import 'package:aya_app/models/prayer_models.dart';
import 'package:aya_app/services/storage_service.dart';

/// The reader's «أذان بدون صوت» switch must remove the sound from the adhan
/// and nothing else: the alarm is still armed for the prayer, with the prayer's
/// name on it, so the notification and the adhan screen still come up. What the
/// Android receiver draws cannot be seen from here; what it is handed can.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const alarmChannel = MethodChannel('com.adhan.app/alarm');
  const systemChannel = MethodChannel('com.quran.aya/system');
  const notificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );

  final armed = <Map<Object?, Object?>>[];

  setUpAll(() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    // The plugin registers its platform in the running app; a test has to.
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(alarmChannel, (call) async {
      if (call.method == 'scheduleExactAlarm') {
        armed.add(call.arguments as Map<Object?, Object?>);
        return true;
      }
      if (call.method == 'schedulePreAdhanAlarm') return true;
      return null;
    });
    messenger.setMockMethodCallHandler(
      systemChannel,
      (call) async => call.method == 'checkExactAlarmPermission' ? true : null,
    );
    messenger.setMockMethodCallHandler(notificationsChannel, (call) async {
      switch (call.method) {
        case 'pendingNotificationRequests':
          return <Object?>[];
        case 'zonedSchedule':
        case 'cancel':
        case 'createNotificationChannel':
          return null;
        default:
          return null;
      }
    });
  });

  tearDownAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(alarmChannel, null);
    messenger.setMockMethodCallHandler(systemChannel, null);
    messenger.setMockMethodCallHandler(notificationsChannel, null);
  });

  PrayerTimeData data() {
    final today = DateTime.now();
    String at(int hour, int minute) {
      final t = DateTime(today.year, today.month, today.day, hour, minute);
      return '${t.hour.toString().padLeft(2, '0')}:'
          '${t.minute.toString().padLeft(2, '0')}';
    }

    return PrayerTimeData(
      fajr: at(23, 50),
      dhuhr: at(23, 51),
      asr: at(23, 52),
      maghrib: at(23, 53),
      isha: at(23, 54),
      sunrise: at(6, 0),
      sunset: at(18, 0),
      imsak: at(4, 30),
      gregorianDate: '2026-12-09',
      hijriDate: '20-06-1448',
      hijriMonth: '6',
      hijriYear: '1448',
    );
  }

  Future<StorageService> storageWith(Map<String, Object> values) async {
    StorageService.resetForTesting();
    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
      ...values,
    });
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('aya_silent_');
    await databaseFactoryFfi.setDatabasesPath(dir.path);
    addTearDown(() async {
      await databaseFactoryFfi.deleteDatabase('${dir.path}/aya_app.db');
      await dir.delete(recursive: true);
    });
    return StorageService.getInstance();
  }

  test('the switch arms the adhan with no sound and still names the prayer', () async {
    final storage = await storageWith({
      'adhan_alert_mode': 'real_reciter',
      'adhan_mode_fajr': 'real_reciter',
      'adhan_silent': true,
    });
    armed.clear();

    await NotificationService().schedulePrayerAlarms(data(), storage);

    final fajr = armed.where((a) => a['prayerName'] == 'الفجر').toList();
    expect(
      fajr,
      isNotEmpty,
      reason: 'the adhan alarm must still be armed when the sound is off',
    );
    expect(
      fajr.first['mp3ResName'],
      '',
      reason: 'a silent adhan must hand the receiver no file to play',
    );
    // Silencing the sound must not move the alarm. Schedule the same day
    // again with the sound on and compare: the two must agree to the
    // millisecond, whatever timezone arithmetic the service does underneath.
    final silentAt = fajr.first['timestamp'];
    await storage.setBool('adhan_silent', false);
    armed.clear();
    await NotificationService().schedulePrayerAlarms(data(), storage);
    final loudFajr = armed.where((a) => a['prayerName'] == 'الفجر').toList();
    expect(loudFajr, isNotEmpty);
    expect(
      silentAt,
      loudFajr.first['timestamp'],
      reason: 'the silent adhan must fire at the same moment as the loud one',
    );
  });

  test('with the switch off the adhan carries its reciter again', () async {
    final storage = await storageWith({
      'adhan_alert_mode': 'real_reciter',
      'adhan_mode_fajr': 'real_reciter',
      'adhan_silent': false,
    });
    armed.clear();

    await NotificationService().schedulePrayerAlarms(data(), storage);

    final fajr = armed.where((a) => a['prayerName'] == 'الفجر').toList();
    expect(fajr, isNotEmpty);
    expect(
      fajr.first['mp3ResName'],
      isNotEmpty,
      reason: 'the default is sound, and it must stay the default',
    );
  });

  test('the switch does not turn the adhan off, only its sound', () async {
    final storage = await storageWith({
      'adhan_alert_mode': 'real_reciter',
      'adhan_mode_fajr': 'real_reciter',
      'adhan_silent': true,
    });
    armed.clear();

    await NotificationService().schedulePrayerAlarms(data(), storage);

    for (final name in ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء']) {
      expect(
        armed.where((a) => a['prayerName'] == name),
        isNotEmpty,
        reason: 'no prayer may lose its adhan because the sound is off',
      );
    }
    for (final a in armed) {
      expect(a['mp3ResName'], '', reason: 'not one adhan may keep its sound');
    }
  });
}
