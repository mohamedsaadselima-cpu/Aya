import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aya_app/data/fiqh_chapters_data.dart';
import 'package:aya_app/screens/fiqh/fiqh_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The teaching tab is an Arabic screen. Every card on it is a prayer whose
/// Arabic name the data already carries, and one of them shipped with the
/// English name as its title, above an Arabic subtitle: «How to pray», «The
/// funeral prayer», «The istikhara prayer».
///
/// This is the shape of defect that keeps reaching the phone, so the test is
/// written as a rule rather than as a list of six names: on the Arabic screen,
/// no card title may be Latin letters alone. A card added later with an English
/// title fails here without anyone remembering to add it to a list.
///
/// The app's own faces are loaded, because the harness's default font draws
/// every glyph as a box and a box is not a letter.
Future<void> _loadFont(String family, String path) async {
  final loader = FontLoader(family);
  loader.addFont(
    Future<ByteData>.value(ByteData.sublistView(File(path).readAsBytesSync())),
  );
  await loader.load();
}

/// Latin letters, digits, spaces and the punctuation an English title uses, and
/// no Arabic letter anywhere: that is what "the English name" looks like.
final _latinOnly = RegExp(r"^[A-Za-z][A-Za-z0-9 '’.,&()\-]*$");

bool _hasArabic(String text) => RegExp(r'[\u0621-\u064A]').hasMatch(text);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;

  setUpAll(() async {
    await _loadFont('NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Variable.ttf');
    await _loadFont('NotoSansArabic', 'assets/fonts/NotoSansArabic-Variable.ttf');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    storage = await StorageService.getInstance();
  });

  testWidgets('no card on the Arabic teaching tab carries an English title',
      (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: FiqhScreen(storage: storage),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Scroll the tab so every card is built, not only the visible ones.
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < 8; i++) {
      await tester.drag(scrollable, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.drag(scrollable, const Offset(0, 400 * 8));
    await tester.pump(const Duration(milliseconds: 60));

    final offenders = <String>[];
    for (final element in find.byType(Text).evaluate()) {
      final data = (element.widget as Text).data;
      if (data == null || data.trim().isEmpty) continue;
      if (_hasArabic(data)) continue;
      if (!_latinOnly.hasMatch(data.trim())) continue;
      offenders.add(data);
    }

    expect(
      offenders,
      isEmpty,
      reason: 'these card titles are English on an Arabic screen: $offenders',
    );

    // The chapters tab had the same defect one layer down: the card led with
    // the English book title, the English summary, an English category badge,
    // and the chips themselves read «All», «Worship Jurisprudence». Every one
    // of those is Arabic in the data, so on this screen no Latin letter belongs
    // in any of them.
    await tester.tap(find.byType(Tab).at(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    final chaptersOffenders = <String>[];
    void collect() {
      for (final element in find.byType(Text).evaluate()) {
        final data = (element.widget as Text).data;
        if (data == null || data.trim().isEmpty) continue;
        if (!RegExp(r'[A-Za-z]').hasMatch(data)) continue;
        if (chaptersOffenders.contains(data)) continue;
        chaptersOffenders.add(data);
      }
    }

    // The chips and the first cards, then every card below them.
    collect();
    final chapterScroll = find.byType(Scrollable).first;
    for (var i = 0; i < 12; i++) {
      await tester.drag(chapterScroll, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 40));
      collect();
    }

    expect(
      chaptersOffenders,
      isEmpty,
      reason: 'these strings on the Arabic chapters tab carry Latin letters: '
          '$chaptersOffenders',
    );
  });
}

String _arabicDigits(int n) {
  const digits = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((d) => digits[int.parse(d)]).join();
}
