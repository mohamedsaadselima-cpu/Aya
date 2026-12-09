import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aya_app/screens/azkar_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The azkar screen draws its own top row of chips, and it is hosted four ways:
/// pushed as a route of its own, inside a Scaffold on the dashboard, inside one
/// on the more tab, and as a tab body under a Scaffold with no app bar. None of
/// those insets the top, so the screen takes the inset itself. These tests put
/// it under a notch, under no inset at all, and in landscape, and check where
/// the row lands.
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

  Future<void> pumpAzkar(
    WidgetTester tester, {
    required EdgeInsets padding,
    required Size logicalSize,
    bool hostedInScaffold = false,
  }) async {
    tester.view.physicalSize = logicalSize * 3;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final screen = hostedInScaffold
        ? Scaffold(body: AzkarScreen(storage: storage))
        : AzkarScreen(storage: storage);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: padding,
              viewPadding: padding,
            ),
            child: screen,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  final row = find.byKey(const Key('azkar-toolbar'));

  testWidgets('the chip row sits below a notch, pushed as its own route',
      (tester) async {
    const notch = EdgeInsets.only(top: 47);
    await pumpAzkar(tester,
        padding: notch, logicalSize: const Size(320, 640));

    expect(row, findsOneWidget);
    expect(tester.getTopLeft(row).dy, greaterThanOrEqualTo(notch.top),
        reason: 'the row must start below the status bar, not behind it');
    expect(tester.takeException(), isNull);
  });

  testWidgets('the chip row sits below a notch inside a Scaffold',
      (tester) async {
    const notch = EdgeInsets.only(top: 47);
    await pumpAzkar(tester,
        padding: notch,
        logicalSize: const Size(320, 640),
        hostedInScaffold: true);

    expect(tester.getTopLeft(row).dy, greaterThanOrEqualTo(notch.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with no inset the row sits at the top, with no phantom gap',
      (tester) async {
    await pumpAzkar(tester,
        padding: EdgeInsets.zero, logicalSize: const Size(320, 640));

    final top = tester.getTopLeft(row).dy;
    expect(top, greaterThanOrEqualTo(0.0));
    expect(top, lessThan(12.0),
        reason: 'a full-screen window with the status bar hidden must not leave '
            'a gap where the inset used to be');
    expect(tester.takeException(), isNull);
  });

  testWidgets('in landscape the row clears a side inset', (tester) async {
    const sideNotch = EdgeInsets.only(left: 47, right: 47);
    await pumpAzkar(tester,
        padding: sideNotch, logicalSize: const Size(640, 320));

    expect(tester.getTopLeft(row).dx, greaterThanOrEqualTo(sideNotch.left),
        reason: 'a notch on the side must not sit over the first chip');
    expect(tester.takeException(), isNull);
  });
}
