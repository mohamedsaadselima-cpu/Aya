import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:aya_app/screens/tasbih_screen.dart';
import 'package:aya_app/services/database_service.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The dhikr strip is one row that scrolls sideways. A custom dhikr can be
/// named anything, and the strip must not grow a second row or squeeze the
/// dhikr chips beside it to nothing because of that name.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (!tester.binding.hasScheduledFrame) return;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a long custom name keeps the dhikr strip on one row', (
    tester,
  ) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    StorageService.resetForTesting();

    final longName = List.filled(
      4,
      'سبحان الله وبحمده سبحان الله العظيم',
    ).join(' ');

    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
      'active_dhikr_key': 'custom:long',
    });

    late Directory directory;
    late StorageService storage;
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('aya_strip_');
      await databaseFactoryFfi.setDatabasesPath(directory.path);
      storage = await StorageService.getInstance();
      final db = await DatabaseService.getInstance();
      await db.addCustomDhikr(
        id: 'long',
        name: longName,
        arabic: 'سُبْحَانَ ٱللَّهِ وَبِحَمْدِهِ',
        target: 33,
      );
    });

    // The narrowest phone the app supports, with enlarged text, is where a
    // wrapping strip shows itself.
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.runAsync(() async {
        await databaseFactoryFfi.deleteDatabase('${directory.path}/aya_app.db');
        await directory.delete(recursive: true);
      });
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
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
    expect(tester.takeException(), isNull);

    // The strip is a sideways scroller, so every chip stays reachable.
    final sideways = tester
        .widgetList<Scrollable>(find.byType(Scrollable))
        .where(
          (s) =>
              s.axisDirection == AxisDirection.left ||
              s.axisDirection == AxisDirection.right,
        );
    expect(
      sideways,
      isNotEmpty,
      reason: 'the dhikr strip must scroll sideways, not wrap',
    );

    final chips = find.byWidgetPredicate(
      (w) => w is ChoiceChip || w is ActionChip,
    );
    expect(chips, findsNWidgets(7), reason: 'five presets, the custom, and +');

    final rects = <Rect>[for (var i = 0; i < 7; i++) tester.getRect(chips.at(i))];
    final firstTop = rects.first.top;
    for (final rect in rects) {
      expect(
        rect.top,
        moreOrLessEquals(firstTop, epsilon: 0.5),
        reason: 'every chip must sit on the same row; the strip wrapped',
      );
    }
    final stripHeight = rects
        .map((r) => r.bottom)
        .reduce((a, b) => a > b ? a : b) -
        rects.map((r) => r.top).reduce((a, b) => a < b ? a : b);
    expect(
      stripHeight,
      lessThan(rects.first.height * 1.5),
      reason: 'the strip is taller than one row of chips',
    );

    // The long name is shortened inside its own chip instead of stretching the
    // strip: it may never be wider than one and a half standard chips, so it
    // cannot push the others off the strip.
    final widestPreset = rects
        .sublist(0, 5)
        .map((r) => r.width)
        .reduce((a, b) => a > b ? a : b);
    final longChip = rects[5];
    expect(
      longChip.width,
      lessThanOrEqualTo(widestPreset * 1.5 + 2),
      reason: 'the custom chip grew past one and a half dhikr chips',
    );
    // And the name is still readable in full where it matters, under the orbit.
    expect(find.text(longName), findsOneWidget);
  });
}
