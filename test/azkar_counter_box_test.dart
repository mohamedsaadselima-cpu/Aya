import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aya_app/screens/azkar_screen.dart';
import 'package:aya_app/services/azkar_ayah_numbers.dart';
import 'package:aya_app/services/azkar_counters.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';
import 'package:aya_app/utils/ayah_mark_display.dart';

/// The counter control on an adhkar card used to take the width of its own
/// text, so a card reading «متبقي 4» was wider than the same card reading «تم».
/// It is one fixed box now, sized on the wide «متبقي N» form.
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

AzkarItem _item(String id) {
  for (final category in AzkarData.allCategories) {
    for (final item in category) {
      if (item.id == id) return item;
    }
  }
  throw StateError('no item $id');
}

Finder _counterButtons() => find.byWidgetPredicate(
  (w) =>
      w is ElevatedButton &&
      w.child is Text &&
      RegExp(r'متبقي|^تم$').hasMatch(((w.child as Text).data) ?? ''),
);

/// Pumps the morning list and scrolls to the tahlil card, then returns every
/// counter control on the screen with its label and width.
Future<Map<String, double>> _pumpToTahlil(
  WidgetTester tester,
  StorageService storage,
) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  await tester.pumpWidget(
    MaterialApp(
      // A new key each pump, so the screen reads the counters again instead of
      // keeping the store it built the first time.
      key: UniqueKey(),
      theme: buildAyaTheme(),
      home: Scaffold(body: AzkarScreen(storage: storage, initialTabIndex: 1)),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));

  final item = _item('m19');
  final target = find.text(
    displayAyahMarks(item.arabic, numbers: kAzkarAyahNumbers[item.id]),
  );
  await tester.scrollUntilVisible(
    target,
    700,
    scrollable: find.byType(Scrollable).last,
    maxScrolls: 40,
  );
  await tester.pump(const Duration(milliseconds: 200));
  await tester.ensureVisible(target);
  await tester.pump(const Duration(milliseconds: 200));

  final buttons = _counterButtons();
  expect(buttons, findsWidgets, reason: 'no counter control on the card');
  final out = <String, double>{};
  for (var i = 0; i < buttons.evaluate().length; i++) {
    final label =
        (((buttons.at(i).evaluate().single.widget) as ElevatedButton).child
                as Text)
            .data!;
    out[label] = tester.getSize(buttons.at(i)).width;
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the counter box keeps one width as its label changes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    late StorageService storage;
    await tester.runAsync(() async {
      await _loadFonts();
      storage = await StorageService.getInstance();
    });
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // The counter part-way through: its control reads «N متبقي».
    final pending = await _pumpToTahlil(tester, storage);
    expect(
      pending.keys.any((k) => k.contains('متبقي')),
      isTrue,
      reason: 'expected a «N متبقي» label, found ${pending.keys}',
    );

    // The same counter finished: its control reads «تم».
    final counters = AzkarCounterStore(storage);
    final counter = azkarCounters['tahlil_daily']!;
    final token = azkarPeriodToken(counter.period, DateTime.now());
    for (var i = 0; i < counter.targets.first; i++) {
      counters.tap(counter, token, 0);
    }
    final done = await _pumpToTahlil(tester, storage);
    expect(
      done.keys.any((k) => k == 'تم'),
      isTrue,
      reason: 'expected a «تم» label, found ${done.keys}',
    );

    final pendingWidths = pending.values.toSet();
    final doneWidths = done.values.toSet();
    expect(
      pendingWidths.length,
      1,
      reason:
          'counter boxes differ in width while reading «N متبقي»: '
          '$pending',
    );
    expect(
      doneWidths.length,
      1,
      reason: 'counter boxes differ in width once one reads «تم»: $done',
    );
    expect(
      doneWidths.single,
      pendingWidths.single,
      reason:
          'the box changed width between «N متبقي» '
          '(${pendingWidths.single}) and «تم» (${doneWidths.single})',
    );
  });
}
