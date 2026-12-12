import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/screens/azkar_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/theme/aya_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The adhkar are not a mushaf: a dhikr has no ayah number, so no ornament is
/// drawn in it. The stored strings do carry U+06DD in the passages they quote,
/// and the King Fahd face draws the Arabic comma as a medallion of its own, so
/// this checks what is actually painted, not what is stored.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> loadFaces() async {
    for (final List<String> face in <List<String>>[
      <String>['KFGQPC Hafs', 'assets/fonts/KFGQPC-Hafs-V30.ttf'],
      <String>['NotoNaskhArabic', 'assets/fonts/NotoNaskhArabic-Variable.ttf'],
      <String>['Scheherazade New', 'assets/fonts/ScheherazadeNew-Regular.ttf'],
      <String>['NotoSansArabic', 'assets/fonts/NotoSansArabic-Variable.ttf'],
      <String>['NotoKufiArabic', 'assets/fonts/NotoKufiArabic-Variable.ttf'],
      <String>['Amiri', 'assets/fonts/Amiri-Regular.ttf'],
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

  testWidgets('no adhkar body draws an ayah ornament', (WidgetTester tester) async {
    await loadFaces();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final StorageService storage =
        await tester.runAsync(StorageService.getInstance) as StorageService;
    ayaMode.value = AyaMode.dew;
    addTearDown(() => ayaMode.value = AyaMode.dark);
    await tester.binding.setSurfaceSize(const Size(360, 780));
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
      home: AzkarScreen(storage: storage),
    ));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
      tester.takeException();
    }

    int bodies = 0;
    final Set<String> families = <String>{};
    for (final RichText rich in tester.widgetList<RichText>(find.byType(RichText))) {
      final String plain = rich.text.toPlainText();
      if (plain.trim().length < 40) continue;
      bodies++;
      expect(plain.contains('\u06DD'), isFalse,
          reason: 'an adhkar body still carries the end-of-ayah mark');
      expect(plain.contains('\u06DE'), isFalse,
          reason: 'an adhkar body still carries the divider ornament');
      final TextStyle? root = rich.text.style;
      if (root?.fontFamily != null) families.add(root!.fontFamily!);
      for (final InlineSpan span in (rich.text as TextSpan).children ?? <InlineSpan>[]) {
        if (span is TextSpan && span.style?.fontFamily != null) {
          families.add(span.style!.fontFamily!);
        }
      }
    }
    expect(bodies, greaterThan(0), reason: 'no adhkar body was painted');
    // The face asked for must be the face that paints. A family name that is
    // not in pubspec falls back silently, which is how the adhkar ended up in
    // a face nobody chose.
    // Mo's instruction: the adhkar are set in the face the mushaf pages use.
    expect(families.contains(Aya.mushafFamily), isTrue,
        reason: 'the adhkar body is not set in the mushaf face: $families');
    await tester.binding.setSurfaceSize(null);
  });

  test('every face the tokens name is bundled', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final Set<String> bundled = <String>{
      for (final RegExpMatch m
          in RegExp(r'-\s*family:\s*(.+)').allMatches(pubspec))
        m.group(1)!.trim(),
    };
    for (final String family in <String>[
      Aya.mushafFamily,
      Aya.naskhFamily,
      Aya.scriptureFamily,
      Aya.sansFamily,
      Aya.kufiFamily,
      Aya.displayFamily,
    ]) {
      expect(bundled.contains(family), isTrue,
          reason: 'the tokens name "$family" but pubspec.yaml bundles $bundled');
    }
  });
}
