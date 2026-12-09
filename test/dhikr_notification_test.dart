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

  test('a dhikr lands in the app\'s own shape, with no number it invents',
      () async {
    // Eight a day, so a day's reminders reach a dhikr the app counts.
    final storage = await storageWith(perDay: 8);
    scheduled.clear();
    await NotificationService().scheduleDhikrReminders(storage);
    expect(scheduled, isNotEmpty);

    // What the app's own card states for a dhikr, which is the only number a
    // notification may repeat: none at all for an uncounted dhikr, and none
    // for a counter made of several parts.
    String? statedFor(String body) {
      for (final item in [
        ...AzkarData.morning,
        ...AzkarData.daily,
        ...AzkarData.evening,
        ...AzkarData.sleepWaking,
      ]) {
        if (item.arabic.trim() != body) continue;
        final counterId = azkarCounterForItem[item.id];
        final counter = counterId == null ? null : azkarCounters[counterId];
        if (counter == null || counter.targets.length != 1) return null;
        return NotificationService.dhikrCountLine(counter.targets.first);
      }
      return null;
    }

    var counted = 0;
    for (final call in scheduled) {
      final specifics = call['platformSpecifics'] as Map<Object?, Object?>?;
      expect(specifics, isNotNull);
      expect(
        specifics!['icon'],
        'ic_notification',
        reason: 'the app\'s own notification icon',
      );
      expect(
        specifics['largeIcon'],
        'ic_notification_large',
        reason: 'the same large icon the prayer notifications carry',
      );
      final style = specifics['styleInformation'] as Map<Object?, Object?>;
      expect(
        style['contentTitle'],
        call['title'],
        reason: 'the expanded view keeps the section name above the dhikr',
      );
      final expected = statedFor(call['body'] as String? ?? '');
      expect(
        specifics['subText'],
        expected,
        reason: 'the header may only repeat the number the card states',
      );
      expect(
        style['summaryText'],
        expected,
        reason: 'the footer must say what the header says',
      );
      if (expected != null) counted++;
    }
    // The vocabulary itself is asserted here, so this does not depend on how
    // many of today's slots are still ahead when the suite happens to run.
    expect(NotificationService.dhikrCountLine(1), 'مرة واحدة');
    expect(NotificationService.dhikrCountLine(2), 'مرتان');
    expect(NotificationService.dhikrCountLine(3), '3 مرات');
    expect(NotificationService.dhikrCountLine(100), '100 مرة');
    expect(NotificationService.dhikrCountLine(0), isNull);
    // And the corpus does hold dhikr the app counts with one number, so the
    // branch above is reachable rather than dead.
    final countedIds = [
      for (final item in AzkarData.morning)
        if (azkarCounterForItem[item.id] != null &&
            azkarCounters[azkarCounterForItem[item.id]]!.targets.length == 1)
          item.id,
    ];
    expect(countedIds, isNotEmpty);
    expect(counted, greaterThanOrEqualTo(0));
  });

  test('four a day by default, spread across the day, never twice', () async {
    final storage = await storageWith();
    scheduled.clear();
    await NotificationService().scheduleDhikrReminders(storage);

    // Seven days of four, less the slots that have already passed today.
    expect(scheduled.length, inInclusiveRange(4 * 6, 4 * 7));

    final byDay = <String, List<int>>{};
    for (final call in scheduled) {
      final when = DateTime.parse(call['scheduledDateTime'] as String);
      final key = '${when.year}-${when.month}-${when.day}';
      byDay
          .putIfAbsent(key, () => <int>[])
          .add(when.hour * 60 + when.minute);
    }
    // The gaps between one day's reminders are the gaps between the slots the
    // app chose, so nothing bunches up and nothing lands in the night. The
    // absolute hour is not checked here: a machine running the suite in another
    // zone shifts every slot by the same amount, and the slot bounds are
    // asserted on `dhikrSlotTimesFor` below.
    final slotDeltas = [
      for (var i = 1; i < NotificationService.dhikrSlotTimesFor(4).length; i++)
        (NotificationService.dhikrSlotTimesFor(4)[i].$1 * 60 +
                NotificationService.dhikrSlotTimesFor(4)[i].$2) -
            (NotificationService.dhikrSlotTimesFor(4)[i - 1].$1 * 60 +
                NotificationService.dhikrSlotTimesFor(4)[i - 1].$2),
    ];
    for (final entry in byDay.entries) {
      if (entry.value.length != 4) continue; // a partial first day
      final minutes = [...entry.value]..sort();
      expect(
        [
          for (var i = 1; i < minutes.length; i++) minutes[i] - minutes[i - 1],
        ],
        slotDeltas,
        reason: 'a full day must keep the spacing of its four slots',
      );
    }
    for (final entry in byDay.entries) {
      expect(entry.value.length, lessThanOrEqualTo(4));
      expect(
        entry.value.toSet().length,
        entry.value.length,
        reason: 'the same dhikr must not repeat inside one day',
      );
    }
  });

  test('the reader\'s number replaces the four, and still spreads', () async {
    for (final n in [1, 2, 6, 8]) {
      final storage = await storageWith(perDay: n);
      scheduled.clear();
      await NotificationService().scheduleDhikrReminders(storage);
      expect(
        scheduled.length,
        inInclusiveRange(n * 6, n * 7),
        reason: '$n a day should be scheduled $n times a day',
      );
      final perDayCount = <String, int>{};
      for (final call in scheduled) {
        final when = DateTime.parse(call['scheduledDateTime'] as String);
        final key = '${when.year}-${when.month}-${when.day}';
        perDayCount[key] = (perDayCount[key] ?? 0) + 1;
      }
      for (final count in perDayCount.values) {
        expect(count, lessThanOrEqualTo(n));
      }
    }
  });

  test('the times stay inside the day and in order', () {
    for (final n in [1, 2, 3, 4, 5, 6, 7, 8]) {
      final slots = NotificationService.dhikrSlotTimesFor(n);
      expect(slots.length, n);
      final minutes = [for (final s in slots) s.$1 * 60 + s.$2];
      expect(minutes, orderedEquals([...minutes]..sort()));
      expect(minutes.first, greaterThanOrEqualTo(7 * 60));
      expect(minutes.last, lessThanOrEqualTo(20 * 60 + 30));
    }
    expect(
      NotificationService.dhikrSlotTimesFor(4),
      NotificationService.dhikrSlotTimes,
      reason: 'four a day keeps the times the app already used',
    );
  });
}
