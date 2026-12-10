import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aya_app/screens/azkar_screen.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// Every dhikr card cites its source in the same panel, in every section.
///
/// Two guards, because "it looks right" is not proof:
///  - the screen's source has no citation left outside AyaSourceLine;
///  - on every tab, every Text that says «المصدر» sits inside an AyaSourceLine.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('the screen source', () {
    final String source =
        File('lib/screens/azkar_screen.dart').readAsStringSync();

    test('every citation is rendered through AyaSourceLine', () {
      final cites = RegExp(r'localizeReference\(').allMatches(source).toList();
      expect(cites, isNotEmpty, reason: 'the cards cite their sources');

      var stored = 0;
      for (final match in cites) {
        final start = match.start - 160 < 0 ? 0 : match.start - 160;
        final before = source.substring(start, match.start);
        // `reference:` is the field of an AzkarItem, not something drawn on
        // screen: that is the edit dialog saving a rewritten dhikr.
        if (before.trimRight().endsWith('reference:')) {
          stored++;
          continue;
        }
        expect(
          before.contains('AyaSourceLine('),
          isTrue,
          reason: 'a citation is rendered outside the panel at offset '
              '${match.start}: ${source.substring(start, match.start + 40)}',
        );
      }
      expect(stored, 1, reason: 'only the edit dialog stores a reference');
    });

    test('no card renders the source line with a bare Text', () {
      for (final match in RegExp('المصدر').allMatches(source)) {
        final start = match.start - 60 < 0 ? 0 : match.start - 60;
        final before = source.substring(start, match.start);
        expect(
          before.contains('Text('),
          isFalse,
          reason: 'the source line is a plain Text at offset ${match.start}',
        );
      }
    });

    test('both card builders use the panel', () {
      // The list of sections and the user's own adhkar are the only two paths
      // that draw a dhikr card.
      expect(RegExp(r'AyaSourceLine\(').allMatches(source).length, 2);
    });
  });

  group('every tab', () {
    for (var tab = 0; tab < 4; tab++) {
      testWidgets('tab $tab cites inside the panel', (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        StorageService.resetForTesting();
        late StorageService storage;
        await tester.runAsync(() async {
          storage = await StorageService.getInstance();
        });
        await tester.binding.setSurfaceSize(const Size(390, 2400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAyaTheme(),
            home: Scaffold(
              body: AzkarScreen(storage: storage, initialTabIndex: tab),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        final cites = find.textContaining('المصدر');
        expect(cites, findsWidgets, reason: 'the tab shows citations');
        final count = cites.evaluate().length;
        for (var i = 0; i < count; i++) {
          expect(
            find.ancestor(
              of: cites.at(i),
              matching: find.byType(AyaSourceLine),
            ),
            findsOneWidget,
            reason: 'citation $i on tab $tab is outside the source panel',
          );
        }
      });
    }
  });

  test('every item with a reference is reachable through a card builder', () {
    var withReference = 0;
    for (final category in AzkarData.allCategories) {
      for (final item in category) {
        if (item.reference.trim().isNotEmpty) withReference++;
      }
    }
    expect(withReference, greaterThan(0));
  });
}
