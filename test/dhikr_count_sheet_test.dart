import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aya_app/screens/settings/settings_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// A sheet the reader opens has to sit on its own ground. The dhikr-count sheet
/// was drawn on the card fill, which is white at 3.5% over the app ground, so
/// the settings rows behind it showed through its title and its body text.
///
/// Run with --update-goldens to write the image:
///   flutter test --update-goldens test/dhikr_count_sheet_test.dart
Future<void> _loadFonts() async {
  const families = <String, List<String>>{
    'NotoSansArabic': <String>['assets/fonts/NotoSansArabic-Variable.ttf'],
    'NotoKufiArabic': <String>['assets/fonts/NotoKufiArabic-Variable.ttf'],
    'NotoNaskhArabic': <String>['assets/fonts/NotoNaskhArabic-Variable.ttf'],
    'Amiri': <String>[
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ],
    'Inter': <String>[
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
      'assets/fonts/Inter-Bold.ttf',
    ],
    'KFGQPC Hafs': <String>['assets/fonts/KFGQPC-Hafs-V30.ttf'],
    'ScheherazadeNew': <String>[
      'assets/fonts/ScheherazadeNew-Regular.ttf',
      'assets/fonts/ScheherazadeNew-Bold.ttf',
    ],
    'Scheherazade New': <String>['assets/fonts/ScheherazadeNew-Regular.ttf'],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final data = await rootBundle.load(path);
      loader.addFont(Future<ByteData>.value(data));
    }
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFonts();
  });

  Future<StorageService> storageWith() async {
    StorageService.resetForTesting();
    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
      // The dhikr row only shows when dhikr notifications are on.
      'dhikr_notifications': true,
    });
    final dir = await Directory.systemTemp.createTemp('aya_dhikr_sheet_');
    await databaseFactoryFfi.setDatabasesPath(dir.path);
    addTearDown(() async {
      await databaseFactoryFfi.deleteDatabase('${dir.path}/aya_app.db');
      await dir.delete(recursive: true);
    });
    return StorageService.getInstance();
  }

  testWidgets('the dhikr-count sheet sits on an opaque ground', (tester) async {
    late StorageService storage;
    await tester.runAsync(() async {
      storage = await storageWith();
    });
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: Scaffold(
          body: SettingsScreen(storage: storage, onThemeChanged: () {}),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final row = find.byKey(const ValueKey('dhikr_per_day_row'));
    await tester.scrollUntilVisible(
      row,
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 60,
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(row, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('عدد الأذكار في اليوم'), findsWidgets);

    // The ground the sheet is painted on: the first Material inside the sheet.
    final sheetMaterial = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Material),
          )
          .first,
    );
    final ground = sheetMaterial.color;
    expect(ground, isNotNull, reason: 'the sheet must paint its own ground');
    expect(
      ground!.a,
      1.0,
      reason: 'the sheet ground is translucent (alpha ${ground.a}), so what is '
          'behind it shows through its text',
    );

  });
}
