import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/screens/azkar_screen.dart';
import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The hadith section left the app: no screens, no databases, no widget. These
/// tests hold that removal in place and prove the sections that stayed, the
/// adhkar above all, still build and render without the hadith assets.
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

  // Storage opens the database, so it is built in the real async zone: an
  // await inside testWidgets runs under fake time and never completes.
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    storage = await StorageService.getInstance();
  });

  group('the hadith section is gone', () {
    test('no hadith asset is listed or present', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('assets/hadith'), isFalse,
          reason: 'no hadith asset may be bundled');
      expect(pubspec.contains('dorar_hadith'), isFalse,
          reason: 'the dorar sharh packages left with the section');
      expect(Directory('assets/hadith').existsSync(), isFalse);
      expect(Directory('assets/hadith_db').existsSync(), isFalse);
      expect(
        File('android/app/src/main/assets/daily_hadith.json').existsSync(),
        isFalse,
        reason: 'the daily hadith asset fed the home-screen widget',
      );
    });

    test('the bundle can no longer serve a hadith asset', () async {
      for (final path in <String>[
        'assets/hadith/grades.json',
        'assets/hadith/printed_numbers/bukhari.json',
        'assets/hadith_db/ara_shamail.db',
      ]) {
        Object? error;
        try {
          await rootBundle.load(path);
        } catch (e) {
          error = e;
        }
        expect(error, isNotNull, reason: '$path must not be loadable');
      }
    });

    test('the screens, services and widget provider are gone', () {
      for (final path in <String>[
        'lib/screens/hadith_screen.dart',
        'lib/screens/hadith_screen_ui.dart',
        'lib/screens/hadith_explanation_screen.dart',
        'lib/services/hadith_database_service.dart',
        'lib/services/sharh_cache_service.dart',
        'lib/services/printed_number_service.dart',
        'lib/models/hadith_models.dart',
        'android/app/src/main/kotlin/com/quran/aya/AyaHadithWidgetProvider.kt',
        'android/app/src/main/res/layout/aya_hadith_widget.xml',
        'android/app/src/main/res/xml/aya_hadith_widget_info.xml',
      ]) {
        expect(File(path).existsSync(), isFalse, reason: path);
      }
    });

    test('the widget provider is unregistered and the others still are',
        () {
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest.contains('AyaHadithWidgetProvider'), isFalse,
          reason: 'a receiver with no class fails the build');
      for (final provider in <String>[
        'AyaWidgetProvider',
        'AyaVerseWidgetProvider',
        'AyaDhikrWidgetProvider',
        'AyaTasbihWidgetProvider',
        'AyaHijriWidgetProvider',
        'AyaNextPrayerWidgetProvider',
        'AyaAsmaulHusnaWidgetProvider',
        'AyaCombinedWidgetProvider',
      ]) {
        expect(manifest.contains('.$provider"'), isTrue,
            reason: '$provider must stay registered');
      }
      final utils =
          File('android/app/src/main/kotlin/com/quran/aya/WidgetUtils.kt')
              .readAsStringSync();
      expect(utils.contains('AyaHadithWidgetProvider'), isFalse,
          reason: 'the update-all list may not name a removed class');
    });

    test('the reader keeps their saved hadith bookmarks', () {
      expect(File('lib/services/storage_service.dart').readAsStringSync(),
          isNot(contains('hadith_bookmarks_purged_v1')),
          reason: 'nothing may wipe the reader\'s saved list');
      final screen =
          File('lib/screens/bookmarks_screen.dart').readAsStringSync();
      expect(screen, contains("getStringList('hadith_bookmarks')"),
          reason: 'the saved list is still read and shown');
      expect(screen, contains('غير متوفر حالياً'),
          reason: 'a saved hadith that no longer exists says so');
      expect(File('lib/services/backup_service.dart').readAsStringSync(),
          isNot(contains("'hadith_bookmarks'")),
          reason: 'the backup set no longer carries the dead key');
    });
  });

  group('what stayed still works with no hadith assets', () {
    test('the adhkar, fiqh, sirah and Quran content is all still there', () {
      expect(AzkarData.allCategories.length, 14);
      for (final category in AzkarData.allCategories) {
        expect(category, isNotEmpty);
        expect(category.first.arabic.trim(), isNotEmpty);
      }
      for (final path in <String>[
        'assets/db/aya_seed.db',
        'assets/books/fiqh_muyassar.json.gz',
        'assets/quran',
        'assets/tafsir',
        'assets/audio',
        'assets/fonts',
      ]) {
        expect(FileSystemEntity.typeSync(path),
            isNot(FileSystemEntityType.notFound),
            reason: path);
      }
    });

    testWidgets('the adhkar screen renders with the hadith assets gone',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640) * 3;
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAyaTheme(),
          home: AzkarScreen(storage: storage),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('azkar-toolbar')), findsOneWidget,
          reason: 'the adhkar screen is the section closest to hadith and must '
              'still build with the hadith assets deleted');
      expect(tester.takeException(), isNull);
      final arabicTexts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .where((d) => d.contains('الله'))
          .toList();
      expect(arabicTexts, isNotEmpty,
          reason: 'the adhkar still draw their Arabic text with no hadith '
              'assets in the bundle');
    });
  });
}
