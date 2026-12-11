import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/screens/sirah_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/theme/aya_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The chapter row carries the reading time and, when the book has pages, a
/// gold chip with the page range. The chip used to be a fixed block, so on the
/// narrowest phone at the largest text scale it was wider than the room left
/// beside the reading time and the row overflowed by 12 px. This pins it at
/// every width and scale the app allows.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // The faces the screen draws with. Without them the text falls back to a
    // wider face and this test measures a phone that does not exist.
    for (final List<String> face in <List<String>>[
      <String>['KFGQPC Hafs', 'assets/fonts/KFGQPC-Hafs-V30.ttf'],
      <String>['NotoNaskhArabic', 'assets/fonts/NotoNaskhArabic-Variable.ttf'],
      <String>['Amiri', 'assets/fonts/Amiri-Regular.ttf'],
      <String>['ScheherazadeNew', 'assets/fonts/ScheherazadeNew-Regular.ttf'],
      <String>['NotoSansArabic', 'assets/fonts/NotoSansArabic-Variable.ttf'],
      <String>['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Variable.ttf'],
    ]) {
      final File f = File(face[1]);
      if (!f.existsSync()) continue;
      final FontLoader loader = FontLoader(face[0])
        ..addFont(Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(f.readAsBytesSync())),
        ));
      await loader.load();
    }
  });

  testWidgets('the chapter row fits at every width and text scale',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final StorageService storage =
        await tester.runAsync(StorageService.getInstance) as StorageService;
    ayaMode.value = AyaMode.dew;
    addTearDown(() => ayaMode.value = AyaMode.dark);

    for (final double width in <double>[320, 360, 390, 412]) {
      for (final double scale in <double>[1.0, 1.3, 1.5]) {
        await tester.binding.setSurfaceSize(Size(width, 844));
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAyaTheme(),
            locale: const Locale('ar'),
            supportedLocales: const <Locale>[Locale('ar')],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (BuildContext context, Widget? child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
            home: SirahScreen(storage: storage),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(seconds: 1));
          expect(
            tester.takeException(),
            isNull,
            reason: 'opening at ${width.toInt()}dp, text scale $scale',
          );
        }
        // The chapters below the first screen, where the chip appears.
        final Finder list = find.byType(Scrollable).first;
        for (int i = 0; i < 10; i++) {
          await tester.drag(list, const Offset(0, -220), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 80));
          expect(
            tester.takeException(),
            isNull,
            reason: 'scrolling at ${width.toInt()}dp, text scale $scale, step $i',
          );
        }
      }
    }
    await tester.binding.setSurfaceSize(null);
  });
}
