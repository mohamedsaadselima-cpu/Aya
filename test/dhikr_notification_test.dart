import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin, FlutterLocalNotificationsPlatform;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:aya_app/services/azkar_counters.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/services/notification_service.dart';
import 'package:aya_app/services/storage_service.dart';

/// What the dhikr notification actually carries: the dhikr text whole, made to
/// be read where it lands, in the app's own gold and icon, with the number the
/// app's own card states and no progress figure of its own.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const notificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  final scheduled = <Map<Object?, Object?>>[];

  setUpAll(() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(notificationsChannel, (call) async {
      if (call.method == 'zonedSchedule') {
        scheduled.add(call.arguments as Map<Object?, Object?>);
        return null;
      }
      return null;
    });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationsChannel, null);
  });

  Future<StorageService> storageWith({int? perDay}) async {
    StorageService.resetForTesting();
    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
      'dhikr_notifications': true,
      if (perDay != null) 'dhikr_per_day': perDay,
    });
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('aya_dhikr_');
    await databaseFactoryFfi.setDatabasesPath(dir.path);
    addTearDown(() async {
      await databaseFactoryFfi.deleteDatabase('${dir.path}/aya_app.db');
      await dir.delete(recursive: true);
    });
    return StorageService.getInstance();
  }

  final known = <String>{
    for (final section in [
      AzkarData.morning,
      AzkarData.daily,
      AzkarData.evening,
      AzkarData.sleepWaking,
    ])
      for (final item in section) item.arabic.trim(),
  };

  test('the dhikr is sent whole, public, at the top of the shade', () async {
    final storage = await storageWith();
    scheduled.clear();
    await NotificationService().scheduleDhikrReminders(storage);
    expect(scheduled, isNotEmpty, reason: 'the reminders must be scheduled');

    for (final call in scheduled) {
      final body = call['body'] as String? ?? '';
      expect(
        known,
        contains(body),
        reason: 'the notification must carry the dhikr exactly as it is',
      );
      expect(
        RegExp(r'\d').hasMatch(call['title'] as String? ?? ''),
        isFalse,
        reason: 'the title names the section and counts nothing',
      );
      final specifics = call['platformSpecifics'] as Map<Object?, Object?>?;
      expect(specifics, isNotNull);
      // 1 is Android's VISIBILITY_PUBLIC: the dhikr is shown on the lock
      // screen instead of a hidden-contents placeholder.
      expect(
        specifics!['visibility'],
        1,
        reason: 'a private notification hides the dhikr on the lock screen',
      );
      // 5 is IMPORTANCE_MAX: the top of the shade, not a quiet entry.
      expect(
        specifics['importance'],
        5,
        reason: 'a quiet channel is one the reader never sees',
      );
      // Nothing counting: no progress bar, no current or maximum figure.
      expect(specifics['showProgress'], isNot(true));
      expect(specifics['progress'] ?? 0, 0);
      expect(specifics['maxProgress'] ?? 0, 0);
    }
  });
}
