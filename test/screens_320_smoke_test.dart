import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aya_app/screens/azkar_screen.dart';
import 'package:aya_app/screens/fiqh/fiqh_screen.dart';
import 'package:aya_app/screens/quran_screen.dart';
import 'package:aya_app/screens/sirah_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The app still opens, and the four screens that survive the hadith removal
/// render at 320dp, the narrowest width the app supports. Arabic only: on this
/// branch the app has one language, and the four screens that keep an English
/// mode (sujood as-sahw, zakat, wudu, salah coach) are not these four.
///
/// This is a smoke test on purpose: it does not judge layout, it fails when a
/// screen throws while building or overflows its width. The app's own fonts are
/// loaded because the test font draws every glyph as a full-width box, which
/// makes every row look wider than it is.
Future<void> _loadFont(String family, String path) async {
  final loader = FontLoader(family);
  loader.addFont(
    Future<ByteData>.value(ByteData.sublistView(File(path).readAsBytesSync())),
  );
  await loader.load();
}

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

  Future<void> pumpAt320(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: Builder(builder: (_) => Scaffold(body: screen)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull,
        reason: 'the screen threw while building at 320dp');
  }

  final screens = <String, Widget Function()>{
    'azkar': () => AzkarScreen(storage: storage),
    'sirah': () => SirahScreen(storage: storage),
    'fiqh': () => FiqhScreen(storage: storage),
    'quran': () => QuranScreen(storage: storage),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} renders at 320dp', (tester) async {
      await pumpAt320(tester, entry.value());
    });
  }
}
