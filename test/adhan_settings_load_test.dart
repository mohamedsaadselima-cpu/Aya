import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:aya_app/screens/settings/adhan_settings_screen.dart';
import 'package:aya_app/services/database_service.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The adhan settings screen must never sit on a spinner because something
/// under it failed. It used to clear its loading flag on the happy path only,
/// so a throw anywhere in the load left it spinning forever with nothing said.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const alarmChannel = MethodChannel('com.adhan.app/alarm');
  late Future<String> Function() originalResolver;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    originalResolver = DatabaseService.databasesPathResolver;
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(alarmChannel, null);
    DatabaseService.databasesPathResolver = originalResolver;
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (!tester.binding.hasScheduledFrame) return;
    }
  }

  testWidgets('a health read that fails still renders the settings', (
    tester,
  ) async {
    StorageService.resetForTesting();
    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
    });
    final dir = await Directory.systemTemp.createTemp('aya_adhan_settings_');
    DatabaseService.databasesPathResolver = () async => dir.path;
    addTearDown(() async {
      await databaseFactoryFfi.deleteDatabase('${dir.path}/aya_app.db');
      await dir.delete(recursive: true);
    });

    // The native side answers with something that is not an alarm list. That
    // is not a PlatformException, so it is not swallowed on the way up.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(alarmChannel, (call) async {
          if (call.method == 'getScheduledAlarms') {
            return <Object?>['not an alarm'];
          }
          return null;
        });

    // The real database work happens here, outside the fake-async zone; the
    // screen then gets the cached service instead of doing I/O mid-pump.
    await tester.runAsync(() async {
      await StorageService.getInstance();
    });

    await tester.pumpWidget(
      MaterialApp(theme: buildAyaTheme(), home: const AdhanSettingsScreen()),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settle(tester);

    expect(
      find.byType(CircularProgressIndicator),
      findsNothing,
      reason: 'the spinner must end even when the health read fails',
    );
    expect(find.text('تعذر قراءة حالة التنبيهات'), findsOneWidget);
    // And the settings themselves are still there, not replaced by an error.
    expect(find.text('تخصيص الصلوات الفردية'), findsOneWidget);
  });

  testWidgets('a database that will not open says so instead of spinning', (
    tester,
  ) async {
    StorageService.resetForTesting();
    DatabaseService.resetForTesting();
    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
    });
    DatabaseService.databasesPathResolver =
        () async => '/proc/aya-not-a-writable-directory';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(alarmChannel, (call) async => null);

    // Fail the open once, here, so the failed future is the one cached and the
    // screen meets it without doing I/O inside the test's fake clock.
    await tester.runAsync(() async {
      try {
        await StorageService.getInstance();
      } catch (_) {
        // Expected: this is the failure under test.
      }
    });

    await tester.pumpWidget(
      MaterialApp(theme: buildAyaTheme(), home: const AdhanSettingsScreen()),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settle(tester);

    expect(
      find.byType(CircularProgressIndicator),
      findsNothing,
      reason: 'a failure to open the database must end the spinner',
    );
    expect(find.text('تعذر فتح إعدادات الأذان'), findsOneWidget);
    expect(find.byKey(const ValueKey('adhan_settings_retry')), findsOneWidget);
  });
}
