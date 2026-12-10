import 'dart:io';

import 'package:aya_app/screens/azkar_screen.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The adhkar, the du'a, the names of Allah and the tasbih are for an Arabic
/// reader. No translation is carried in their data, no toggle offers one, and
/// nothing renders an English line where the translation used to sit.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = Directory.systemTemp.createTempSync('adhkar_no_translation');
    await databaseFactoryFfi.setDatabasesPath(dir.path);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    storage = await StorageService.getInstance();
  });

  group('the data carries no translation', () {
    test('azkar_data.dart has no translation or transliteration field', () {
      final source = File('lib/services/azkar_data.dart').readAsStringSync();
      expect(source.contains('translation'), isFalse,
          reason: 'the field is deleted from AzkarItem and NameOfAllah, not '
              'left unused');
      expect(source.contains('transliteration'), isFalse,
          reason: 'the Latin transliteration is deleted the same way');
    });

    test('every dhikr still carries its Arabic and its reference', () {
      expect(AzkarData.allCategories.length, 16);
      for (final category in AzkarData.allCategories) {
        expect(category, isNotEmpty);
        for (final item in category) {
          expect(item.arabic.trim(), isNotEmpty, reason: item.id);
          expect(item.count, greaterThan(0), reason: item.id);
        }
      }
    });

    test('the tasbih presets carry no translation', () {
      final source = File('lib/screens/tasbih_screen.dart').readAsStringSync();
      expect(source.contains("'translation'"), isFalse);
      expect(source.contains('_translationText'), isFalse);
      expect(source.contains('transliteration'), isFalse);
    });
  });

  group('the screen shows no translation and offers no toggle', () {
    testWidgets('the adhkar screen renders Arabic only', (tester) async {
      tester.view.physicalSize = const Size(400, 900) * 3;
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAyaTheme(),
          home: AzkarScreen(storage: storage),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('azkar-toolbar')), findsOneWidget);
      expect(tester.takeException(), isNull);

      expect(find.text('إظهار الترجمة'), findsNothing,
          reason: 'the translation toggle is gone');
      expect(find.text('Show Translation'), findsNothing);

      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .toList();
      expect(texts.any((d) => d.contains('الله')), isTrue,
          reason: 'the Arabic dhikr is still drawn');
      // The opening dhikr's old English rendering must not appear anywhere.
      expect(texts.any((d) => d.contains('There is no deity but He')), isFalse);
      expect(texts.any((d) => d.contains('Glory be to Allah')), isFalse);

      expect(find.text('النطق اللاتيني'), findsNothing,
          reason: 'the transliteration toggle is gone too');
      expect(find.text('Transliteration'), findsNothing);

      // Nothing writes the dead keys back.
      expect(storage.getBool('azkar_show_translation', defaultValue: false),
          isFalse);
      expect(
          storage.getBool('azkar_show_transliteration', defaultValue: false),
          isFalse);
    });

    testWidgets('the share text has no gap where the translation sat',
        (tester) async {
      final source = File('lib/screens/azkar_screen.dart').readAsStringSync();
      expect(source.contains(r'${item.translation}'), isFalse,
          reason: 'the share text would otherwise leave an empty paragraph');
      expect(source.contains('translationText:'), isFalse,
          reason: 'the share card would otherwise draw an empty block');
    });
  });
}
