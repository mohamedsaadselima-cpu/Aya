import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aya_app/screens/azkar_screen.dart';
import 'package:aya_app/services/azkar_counters.dart';
import 'package:aya_app/services/azkar_ayah_numbers.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/utils/ayah_mark_display.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The same five cards on the app's real ground, for judging the look.
///
/// Run with --update-goldens to write the images:
///   flutter test --update-goldens test/azkar_counter_cards_test.dart
Future<void> _loadFonts() async {
  // Every family the app declares, under the name the theme asks for. Without
  // them the test renderer draws boxes and the images say nothing.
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
    'Scheherazade New': <String>[
      'assets/fonts/ScheherazadeNew-Regular.ttf',
    ],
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

AzkarItem _item(String id) {
  for (final category in AzkarData.allCategories) {
    for (final item in category) {
      if (item.id == id) return item;
    }
  }
  throw StateError('no item $id');
}

Future<void> _pumpCard(
  WidgetTester tester, {
  required StorageService storage,
  required int tabIndex,
  required String itemId,
  required String golden,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 2400));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAyaTheme(),
      home: Scaffold(
        body: AzkarScreen(storage: storage, initialTabIndex: tabIndex),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));

  final item = _item(itemId);
  // The card paints its end-of-ayah marks, so the finder has to look for what
  // is on screen, not for the stored string.
  final target = find.text(
    displayAyahMarks(item.arabic, numbers: kAzkarAyahNumbers[item.id]),
  );
  // The after-prayer card is the first in its tab, so it is already at the top
  // of the list and scrolling would only push its counter row under the bar.
  if (itemId == 'p5' || itemId == 'm2') {
    final card = find.ancestor(of: target, matching: find.byType(Card)).first;
    await expectLater(
      find.byType(Scaffold).first,
      matchesGoldenFile('goldens/dark_$golden'),
    );
    return;
  }
  await tester.scrollUntilVisible(
    target,
    700,
    scrollable: find.byType(Scrollable).last,
    maxScrolls: 40,
  );
  await tester.pump(const Duration(milliseconds: 200));
  await tester.ensureVisible(target);
  await tester.pump(const Duration(milliseconds: 200));

  // The whole screen, so the card is painted on the app's own ground instead
  // of the test's white surface: a card captured alone shows its translucent
  // fill over white, which is not what a phone shows.
  await expectLater(
    find.byType(Scaffold).first,
    matchesGoldenFile('goldens/dark_$golden'),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFonts();
  });

  testWidgets('tahlil daily counter, completed today', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });
    final counters = AzkarCounterStore(storage);
    final counter = azkarCounters['tahlil_daily']!;
    final token = azkarPeriodToken(counter.period, DateTime.now());
    for (var i = 0; i < counter.targets.first; i++) {
      counters.tap(counter, token, 0);
    }

    await _pumpCard(
      tester,
      storage: storage,
      tabIndex: 0,
      itemId: 'm19',
      golden: 'azkar_tahlil_daily.png',
    );
  });

  testWidgets('istighfar daily counter', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });

    await _pumpCard(
      tester,
      storage: storage,
      tabIndex: 0,
      itemId: 'm22',
      golden: 'azkar_istighfar_daily.png',
    );
  });

  testWidgets('subhan Allah wa bihamdih, morning card', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });
    final counters = AzkarCounterStore(storage);
    final counter = azkarCounters['subhan_morning']!;
    final token = azkarPeriodToken(counter.period, DateTime.now());
    for (var i = 0; i < counter.targets.first; i++) {
      counters.tap(counter, token, 0);
    }

    await _pumpCard(
      tester,
      storage: storage,
      tabIndex: 0,
      itemId: 'm17',
      golden: 'azkar_subhan_morning.png',
    );
  });

  testWidgets('subhan Allah wa bihamdih, evening card, nothing claimed',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });

    await _pumpCard(
      tester,
      storage: storage,
      tabIndex: 1,
      itemId: 'e17',
      golden: 'azkar_subhan_evening.png',
    );
  });

  testWidgets("the mu'awwidhat card paints its ayah numbers", (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });

    await _pumpCard(
      tester,
      storage: storage,
      tabIndex: 0,
      itemId: 'm2',
      golden: 'azkar_muawwidhat.png',
    );
  });

  testWidgets('after-prayer 33+33+34', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });

    await _pumpCard(
      tester,
      storage: storage,
      tabIndex: 2,
      itemId: 'p5',
      golden: 'azkar_after_prayer.png',
    );
  });

  testWidgets('the header counts what the cards count', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });

    // The tahlil is done today, so the morning tab counts one, and the merit
    // items are not work, so they are not in the denominator.
    final counters = AzkarCounterStore(storage);
    final tahlil = azkarCounters['tahlil_daily']!;
    final token = azkarPeriodToken(tahlil.period, DateTime.now());
    for (var i = 0; i < tahlil.targets.first; i++) {
      counters.tap(tahlil, token, 0);
    }

    await tester.binding.setSurfaceSize(const Size(390, 1400));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: Scaffold(
          body: AzkarScreen(storage: storage, initialTabIndex: 0),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    bool isWork(AzkarItem i) =>
        !i.freeCount &&
        !azkarMeritItems.contains(i.id) &&
        !azkarQuietCountItems.contains(i.id) &&
        (azkarCounterForItem.containsKey(i.id) ||
            azkarNoteCount(i.howMany) != null);

    final morning = AzkarData.morning.where(isWork).length;
    expect(find.text('1/$morning'), findsWidgets,
        reason: 'the completed tahlil has to show in the morning count');

    // Work is a card that asks for a number: merit statements, free counters
    // and cards whose note states no count are all out of the denominator.
    final work = AzkarData.forgivenessTawbah.where(isWork).length;
    expect(find.text('0/$work'), findsWidgets,
        reason: 'merit items are not work and stay out of the denominator');
  });

  testWidgets('the same day seen from the evening tab', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });
    final counters = AzkarCounterStore(storage);
    final tahlil = azkarCounters['tahlil_daily']!;
    final token = azkarPeriodToken(tahlil.period, DateTime.now());
    for (var i = 0; i < tahlil.targets.first; i++) {
      counters.tap(tahlil, token, 0);
    }

    await _pumpCard(
      tester,
      storage: storage,
      tabIndex: 1,
      itemId: 'e19',
      golden: 'azkar_tahlil_seen_from_evening.png',
    );
  });
}
