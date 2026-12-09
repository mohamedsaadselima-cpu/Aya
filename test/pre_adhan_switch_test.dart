import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin, FlutterLocalNotificationsPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:aya_app/models/prayer_models.dart';
import 'package:aya_app/services/notification_service.dart';
import 'package:aya_app/services/storage_service.dart';

/// The pre-adhan alert: one plain on/off switch per prayer and a duration the
/// reader sets a minute at a time. With the switch off the prayer gets no
/// pre-adhan alarm, and its adhan is armed exactly where it was before.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const alarmChannel = MethodChannel('com.adhan.app/alarm');
  const systemChannel = MethodChannel('com.quran.aya/system');
  const notificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );

  final adhans = <Map<Object?, Object?>>[];
  final preAdhans = <Map<Object?, Object?>>[];

  setUpAll(() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(alarmChannel, (call) async {
      if (call.method == 'scheduleExactAlarm') {
        adhans.add(call.arguments as Map<Object?, Object?>);
        return true;
      }
      if (call.method == 'schedulePreAdhanAlarm') {
        preAdhans.add(call.arguments as Map<Object?, Object?>);
        return true;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(
      systemChannel,
      (call) async => call.method == 'checkExactAlarmPermission' ? true : null,
    );
    messenger.setMockMethodCallHandler(notificationsChannel, (call) async {
      return null;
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
      'adhan_alert_mode': 'real_reciter',
      ...values,
    });
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('aya_preadhan_');
    await databaseFactoryFfi.setDatabasesPath(dir.path);
    addTearDown(() async {
      await databaseFactoryFfi.deleteDatabase('${dir.path}/aya_app.db');
      await dir.delete(recursive: true);
    });
    return StorageService.getInstance();
  }

  Map<Object?, Object?>? preFor(String prayerName) {
    for (final call in preAdhans) {
      if (call['prayerName'] == prayerName) return call;
    }
    return null;
  }

  /// The adhan this pre-adhan alert is counting down to: the same prayer, the
  /// stored number of minutes later, to the millisecond. The times themselves
  /// are the app's computed ones, so the relationship is what is checked.
  int? adhanBehind(Map<Object?, Object?> pre) {
    final target =
        (pre['timestamp'] as int) + (pre['minutesBefore'] as int) * 60000;
    for (final adhan in adhans) {
      if (adhan['prayerName'] == pre['prayerName'] &&
          adhan['timestamp'] == target) {
        return target;
      }
    }
    return null;
  }

  test('with no switch set, every prayer keeps the alert it already had',
      () async {
    final storage = await storageWith({});
    adhans.clear();
    preAdhans.clear();

    await NotificationService().schedulePrayerAlarms(data(), storage);

    // The defaults are the ones the app shipped with: Fajr 20, Dhuhr 15,
    // Asr 15, Maghrib 10, Isha 15 minutes before the adhan.
    final expected = <String, int>{
      'الفجر': 20,
      'الظهر': 15,
      'العصر': 15,
      'المغرب': 10,
      'العشاء': 15,
    };
    for (final entry in expected.entries) {
      final call = preFor(entry.key);
      expect(
        call,
        isNotNull,
        reason: '${entry.key} lost its pre-adhan alert by default',
      );
      expect(
        call!['minutesBefore'],
        entry.value,
        reason: '${entry.key} must keep its own default duration',
      );
      expect(
        adhanBehind(call),
        isNotNull,
        reason: '${entry.key} must fire its stored minutes before its adhan',
      );
    }
  });

  test('a single minute is a duration the reader can choose', () async {
    final storage = await storageWith({
      'pre_adhan_fajr_minutes': 1,
      'pre_adhan_dhuhr_minutes': 7,
      'pre_adhan_maghrib_minutes': 60,
    });
    adhans.clear();
    preAdhans.clear();

    await NotificationService().schedulePrayerAlarms(data(), storage);

    final fajr = preFor('الفجر');
    expect(fajr, isNotNull);
    expect(fajr!['minutesBefore'], 1);
    expect(
      adhanBehind(fajr),
      isNotNull,
      reason: 'one minute before Fajr has to be one minute, not five',
    );

    final dhuhr = preFor('الظهر');
    expect(dhuhr, isNotNull);
    expect(
      adhanBehind(dhuhr!),
      isNotNull,
      reason: 'a step of one minute has to land on the minute asked for',
    );

    final maghrib = preFor('المغرب');
    expect(maghrib, isNotNull);
    expect(
      adhanBehind(maghrib!),
      isNotNull,
      reason: 'the hour end of the slider must arm a full hour early',
    );
  });

  test('the switch off leaves the adhan exactly where it was', () async {
    final storage = await storageWith({});
    adhans.clear();
    preAdhans.clear();
    await NotificationService().schedulePrayerAlarms(data(), storage);
    final fajrAdhanOn = [
      for (final a in adhans)
        if (a['prayerName'] == 'الفجر') a['timestamp'],
    ];
    expect(preFor('الفجر'), isNotNull);

    await storage.setBool('pre_adhan_fajr_enabled', false);
    adhans.clear();
    preAdhans.clear();
    await NotificationService().schedulePrayerAlarms(data(), storage);

    expect(
      preFor('الفجر'),
      isNull,
      reason: 'the switch is off, so no pre-adhan alarm may be armed',
    );
    final fajrAdhanOff = [
      for (final a in adhans)
        if (a['prayerName'] == 'الفجر') a['timestamp'],
    ];
    expect(
      fajrAdhanOff,
      isNotEmpty,
      reason: 'turning the pre-adhan alert off must never turn the adhan off',
    );
    expect(
      fajrAdhanOff,
      fajrAdhanOn,
      reason: 'every Fajr adhan must fire at the same moment with the switch '
          'off as it did with the switch on',
    );
    // And the other prayers keep their alerts.
    expect(preFor('الظهر'), isNotNull);
  });

  test('the alert keeps the sound the reader chose', () async {
    final storage = await storageWith({
      'pre_adhan_fajr_mode': 'sound',
      'pre_adhan_fajr_minutes': 12,
    });
    adhans.clear();
    preAdhans.clear();

    await NotificationService().schedulePrayerAlarms(data(), storage);

    final fajr = preFor('الفجر');
    expect(fajr, isNotNull);
    expect(fajr!['alertMode'], 'sound');
    expect(fajr['minutesBefore'], 12);
  });
}
