import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:aya_app/screens/tasbih_screen.dart';
import 'package:aya_app/services/database_service.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/services/translation_service.dart';
import 'package:aya_app/widgets/aya_tasbih_orbit.dart';

/// Settles the screen without the unbounded wait of pumpAndSettle: the
/// loading state draws a CircularProgressIndicator, which schedules frames
/// forever, so pumpAndSettle would never return. Pump in bounded steps and
/// stop as soon as nothing is scheduled.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (!tester.binding.hasScheduledFrame) return;
  }
}

/// The screen writes to SQLite and prefs on every action, and each of those
/// awaits needs a turn of the real event loop followed by a pump before the
/// next one can start. Alternate the two a few times so a multi-await handler
/// can run to completion.
Future<void> settleWithIo(WidgetTester tester, {int cycles = 8}) async {
  for (var i = 0; i < cycles; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    await settle(tester);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('long text, ID-based edit/delete and counter migration', (
    tester,
  ) async {
    final captured = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (d) {
      captured.add(d);
      previous?.call(d);
    };
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    StorageService.resetForTesting();
    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
      'active_dhikr_name': 'Same name',
      'tasbih_count_Same name': 7,
    });
    TranslationService.setLanguage('en');

    final longArabic = List.filled(
      50,
      'سُبْحَانَ اللهِ وَبِحَمْدِهِ',
    ).join(' ');
    final longTranslation = List.filled(
      25,
      'Glory and praise be to Allah.',
    ).join(' ');

    // Real file and SQLite work has to run outside the fake async zone the
    // test body runs in, or the awaits never complete.
    late Directory directory;
    late StorageService storage;
    late DatabaseService db;
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('aya_tasbih_');
      await databaseFactoryFfi.setDatabasesPath(directory.path);
      storage = await StorageService.getInstance();
      db = await DatabaseService.getInstance();
      await db.addCustomDhikr(
        id: 'a',
        name: 'Same name',
        arabic: longArabic,
        target: 100,
      );
      await db.addCustomDhikr(
        id: 'b',
        name: 'Same name',
        arabic: 'الحمد لله',
        target: 33,
      );
    });

    // Narrow display and enlarged text are deliberate regression constraints.
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      TranslationService.setLanguage('ar');
      await tester.runAsync(() async {
        // The DatabaseService singleton owns its handle until process exit.
        // Close it through the SQLite factory before removing the temp files.
        await databaseFactoryFfi.deleteDatabase('${directory.path}/aya_app.db');
        await directory.delete(recursive: true);
      });
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.5)),
          child: child!,
        ),
        home: TasbihScreen(storage: storage),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await settle(tester);
    FlutterError.onError = previous;
    for (final d in captured) {
      // ignore: avoid_print
      print('DIAG >>> ${d.toString()}');
    }
    expect(tester.takeException(), isNull);
    expect(find.text(longArabic), findsOneWidget);
    // The translation is gone from the screen: the dhikr text stays, nothing
    // English is rendered under it.
    expect(find.text(longTranslation), findsNothing);
    final arabicRect = tester.getRect(find.text(longArabic));
    expect(arabicRect.height, greaterThan(90));
    // The counter orbit replaced the old CircularProgressIndicator ring; it
    // still has to sit below the dhikr text.
    final orbit = find.byType(AyaTasbihOrbit);
    expect(orbit, findsOneWidget);
    expect(tester.getRect(orbit).top, greaterThan(arabicRect.bottom));
    expect(storage.getInt('tasbih_count_custom:a'), 7);
    expect(storage.getInt('tasbih_count_custom:b'), 7);
    expect(storage.getString('active_dhikr_key'), 'custom:a');

    // Incrementing one duplicate must not alter its sibling's snapshot.
    // The counter surface is the orbit; the ScaleTransition this used to tap
    // was removed with the v1.5.8 redesign and no longer exists on the screen.
    await tester.ensureVisible(find.byType(AyaTasbihOrbit));
    await tester.tap(find.byType(AyaTasbihOrbit));
    await tester.pump(const Duration(milliseconds: 600));
    await settle(tester);
    expect(storage.getInt('tasbih_count_custom:a'), 8);
    expect(storage.getInt('tasbih_count_custom:b'), 7);
    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await settle(tester);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Renamed');
    await tester.enterText(fields.at(1), 'سبحان الله');
    await tester.enterText(fields.at(2), '٠');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter a whole number from 1 to 1000000'), findsOneWidget);
    await tester.enterText(fields.at(2), '۱۲۳');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settleWithIo(tester);
    final edited = (await tester.runAsync(() => db.getCustomDhikrs()))!
        .firstWhere((d) => d['id'] == 'a');
    expect(edited['name'], 'Renamed');
    expect(edited['target'], 123);
    expect(storage.getInt('tasbih_count_custom:a'), 8);
    expect(storage.getString('active_dhikr_key'), 'custom:a');

    // Cancel must preserve the row; confirmation removes only that ID.
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await settle(tester);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect((await tester.runAsync(() => db.getCustomDhikrs()))!.length, 2);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Delete').last);
    await settleWithIo(tester);
    expect(
      (await tester.runAsync(() => db.getCustomDhikrs()))!.single['id'],
      'b',
    );
    expect(storage.getString('active_dhikr_key'), 'SubhanAllah');
    expect(
      storage.getString('widget_tasbih_count_key'),
      'tasbih_count_SubhanAllah',
    );
    expect(StorageService.prefs.containsKey('tasbih_count_custom:a'), isFalse);
    expect(find.text('Edit'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await settle(tester);
  });
}
