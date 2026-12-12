import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/models/offline_surahs.dart';
import 'package:aya_app/screens/surah_reader/surah_pager_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/theme/aya_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The pager builds its neighbouring pages ahead of the drag now, so a swipe
/// must still land on the surah it was aimed at, including a fast fling that
/// skips a page. The reader's body cannot be pumped here (it holds timers and a
/// database handle), but the page's own header can, and the header names the
/// surah that is on screen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> loadFaces() async {
    for (final List<String> face in <List<String>>[
      <String>['KFGQPC Hafs', 'assets/fonts/KFGQPC-Hafs-V30.ttf'],
      <String>['NotoNaskhArabic', 'assets/fonts/NotoNaskhArabic-Variable.ttf'],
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
  }

  Future<void> pumpPager(WidgetTester tester, StorageService storage, int number) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      theme: buildAyaTheme(),
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: SurahPagerScreen(
        initialSurah: allOfflineSurahs.firstWhere((s) => s.number == number),
        storage: storage,
      ),
    ));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
      tester.takeException();
    }
  }

  bool showsSurah(WidgetTester tester, int number) {
    final String name = allOfflineSurahs.firstWhere((s) => s.number == number).name;
    return find
        .byWidgetPredicate((Widget w) =>
            w is Text && (w.data ?? '').contains(name))
        .evaluate()
        .isNotEmpty;
  }

  testWidgets('a fast fling lands on the next surah, and one page back',
      (WidgetTester tester) async {
    await loadFaces();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final StorageService storage =
        await tester.runAsync(StorageService.getInstance) as StorageService;
    ayaMode.value = AyaMode.dew;
    addTearDown(() => ayaMode.value = AyaMode.dark);

    await pumpPager(tester, storage, 2);
    expect(showsSurah(tester, 2), isTrue, reason: 'al-Baqarah should be open');

    // A fast fling to the next surah. In an RTL pager the next page is reached
    // by dragging towards the start edge, which is a positive dx here.
    await tester.fling(find.byType(PageView), const Offset(400, 0), 3000);
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      tester.takeException();
    }
    print('after forward fling: shows2=${showsSurah(tester, 2)} shows3=${showsSurah(tester, 3)}');
    expect(showsSurah(tester, 3), isTrue,
        reason: 'after a fling the pager should show Aal-Imran');

    // And back again.
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 3000);
    for (int i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      tester.takeException();
    }
    expect(showsSurah(tester, 2), isTrue,
        reason: 'a fling back should land on al-Baqarah again');
    // The reader arms timers of its own (the zoom pill, the position save).
    // Drain them so a passing assertion is not reported as a pending timer.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 11));
    await tester.binding.setSurfaceSize(null);
  });
}
