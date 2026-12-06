import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:aya_app/screens/tasbih_screen.dart';
import 'package:aya_app/services/database_service.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/services/translation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('long text, ID-based edit/delete and counter migration', (
    tester,
  ) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final directory = await Directory.systemTemp.createTemp('aya_tasbih_');
    await databaseFactoryFfi.setDatabasesPath(directory.path);
    StorageService.resetForTesting();
    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
      'active_dhikr_name': 'Same name',
      'tasbih_count_Same name': 7,
    });
    TranslationService.setLanguage('en');
    final storage = await StorageService.getInstance();
    final db = await DatabaseService.getInstance();
    final longArabic = List.filled(
      50,
      'سُبْحَانَ اللهِ وَبِحَمْدِهِ',
    ).join(' ');
    final longTranslation = List.filled(
      25,
      'Glory and praise be to Allah.',
    ).join(' ');
    await db.addCustomDhikr(
      id: 'a',
      name: 'Same name',
      arabic: longArabic,
      translation: longTranslation,
      target: 100,
    );
    await db.addCustomDhikr(
      id: 'b',
      name: 'Same name',
      arabic: 'الحمد لله',
      target: 33,
    );

    // Narrow display and enlarged text are deliberate regression constraints.
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      TranslationService.setLanguage('ar');
      // The DatabaseService singleton owns its handle until process exit.
      // Close it through the SQLite factory before removing the temp files.
      await databaseFactoryFfi.deleteDatabase('${directory.path}/aya_app.db');
      await directory.delete(recursive: true);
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
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(longArabic), findsOneWidget);
    expect(find.text(longTranslation), findsOneWidget);
    final arabicRect = tester.getRect(find.text(longArabic));
    expect(arabicRect.height, greaterThan(90));
    final circle = find.byType(CircularProgressIndicator);
    expect(tester.getRect(circle).top, greaterThan(arabicRect.bottom));
    expect(storage.getInt('tasbih_count_custom:a'), 7);
    expect(storage.getInt('tasbih_count_custom:b'), 7);
    expect(storage.getString('active_dhikr_key'), 'custom:a');

    // Incrementing one duplicate must not alter its sibling's snapshot.
    await tester.ensureVisible(find.byType(ScaleTransition).last);
    await tester.tap(find.byType(ScaleTransition).last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(storage.getInt('tasbih_count_custom:a'), 8);
    expect(storage.getInt('tasbih_count_custom:b'), 7);
    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Renamed');
    await tester.enterText(fields.at(1), 'سبحان الله');
    await tester.enterText(fields.at(3), '٠');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a whole number from 1 to 1000000'), findsOneWidget);
    await tester.enterText(fields.at(3), '۱۲۳');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    final edited = (await db.getCustomDhikrs()).firstWhere(
      (d) => d['id'] == 'a',
    );
    expect(edited['name'], 'Renamed');
    expect(edited['target'], 123);
    expect(storage.getInt('tasbih_count_custom:a'), 8);
    expect(storage.getString('active_dhikr_key'), 'custom:a');

    // Cancel must preserve the row; confirmation removes only that ID.
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect((await db.getCustomDhikrs()).length, 2);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete').last);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect((await db.getCustomDhikrs()).single['id'], 'b');
    expect(storage.getString('active_dhikr_key'), 'SubhanAllah');
    expect(
      storage.getString('widget_tasbih_count_key'),
      'tasbih_count_SubhanAllah',
    );
    expect(StorageService.prefs.containsKey('tasbih_count_custom:a'), isFalse);
    expect(find.text('Edit'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
