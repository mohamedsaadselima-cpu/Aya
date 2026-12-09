import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aya_app/screens/quran_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The surah list draws its own search bar at the top and is opened as
/// `Scaffold(body: QuranScreen(...))`, which carries no app bar and so insets
/// nothing. These tests put it under a notch, under no inset at all, and in
/// landscape, and check where the search bar lands.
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

  Future<void> pumpQuran(
    WidgetTester tester, {
    required EdgeInsets padding,
    required Size logicalSize,
  }) async {
    tester.view.physicalSize = logicalSize * 3;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: padding,
              viewPadding: padding,
            ),
            // The host every call site uses: a Scaffold with no app bar.
            child: Scaffold(body: QuranScreen(storage: storage)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  final bar = find.byKey(const Key('quran-toolbar'));

  testWidgets('the search bar sits below a notch', (tester) async {
    const notch = EdgeInsets.only(top: 47);
    await pumpQuran(tester, padding: notch, logicalSize: const Size(320, 640));

    expect(bar, findsOneWidget);
    expect(tester.getTopLeft(bar).dy, greaterThanOrEqualTo(notch.top),
        reason: 'the search bar must start below the status bar, not behind it');
  });

  testWidgets('with no inset the bar sits at the top, with no phantom gap',
      (tester) async {
    await pumpQuran(tester,
        padding: EdgeInsets.zero, logicalSize: const Size(320, 640));

    final top = tester.getTopLeft(bar).dy;
    expect(top, greaterThanOrEqualTo(0.0));
    expect(top, lessThan(12.0),
        reason: 'a full-screen window with the status bar hidden must not leave '
            'a gap where the inset used to be');
  });

  testWidgets('in landscape the bar clears a side inset', (tester) async {
    const sideNotch = EdgeInsets.only(left: 47, right: 47);
    await pumpQuran(tester,
        padding: sideNotch, logicalSize: const Size(640, 320));

    expect(tester.getTopLeft(bar).dx, greaterThanOrEqualTo(sideNotch.left),
        reason: 'a notch on the side must not sit over the search field');
  });
}
