import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common/utils/utils.dart';

import 'package:aya_app/models/quran_models.dart';
import 'package:aya_app/screens/surah_reader/surah_reader_screen.dart';
import 'package:aya_app/services/local_quran_service.dart';
import 'package:aya_app/services/storage_service.dart';

/// Builds up to 1.9.8 offered the seven non-Hafs readings, so an install could
/// carry `quran_script_type` set to one of them. The app now offers Hafs only.
/// The pager corrects the stored preference, but the reader is reachable on its
/// own, and it used to check the wider `supportedScripts` set (which still lists
/// the seven), so a stored Warsh reading passed its guard and the reader drew a
/// text the app no longer offers. These tests hold the reader to what the app
/// offers, not to what is still bundled.
const Surah _surah = Surah(
  number: 1,
  name: 'الفاتحة',
  englishName: 'Al-Fatihah',
  englishNameTranslation: 'The Opening',
  numberOfAyahs: 7,
  revelationType: 'Meccan',
);

/// Pumps the reader once. initState runs the guard; the data load that follows
/// has no database in a widget test, and nothing after the guard is under test.
Future<void> _pumpReader(WidgetTester tester, StorageService storage) async {
  await tester.pumpWidget(
    MaterialApp(home: SurahReaderScreen(surah: _surah, storage: storage)),
  );
  await tester.pump();
  await tester.pumpWidget(const SizedBox.shrink());
  // The reader's data loads reach a real sqlite database (DatabaseService
  // switches to the FFI factory) and queue behind its lock. Fake async never
  // lets that I/O finish, so the queued calls have to be drained by advancing
  // the clock; the lock warning they would otherwise print is turned off in
  // setUp.
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(seconds: 11));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;

  // Preferences are mocked and read in setUp, never inside the test body: the
  // test body runs in a fake-async zone where the platform-channel futures that
  // SharedPreferences returns never complete.
  void mockScript(String script) {
    setUp(() async {
      // The reader's queries cannot complete under fake async, so advancing the
      // clock trips sqflite's ten second lock warning. Nothing is actually
      // locked; the warning is a test artefact, so it is turned off here.
      setLockWarningInfo(callback: () {});
      SharedPreferences.setMockInitialValues(<String, Object>{
        'quran_script_type': script,
      });
      StorageService.resetForTesting();
      storage = await StorageService.getInstance();
    });
  }

  group('a stored Warsh reading', () {
    mockScript('warsh');

    testWidgets('falls back to Hafs and is rewritten', (tester) async {
      // The seven texts are still bundled, so supportedScripts still lists
      // warsh; only offeredScripts decides what the app offers.
      expect(LocalQuranService.supportedScripts, contains('warsh'));
      expect(LocalQuranService.offeredScripts, isNot(contains('warsh')));
      expect(storage.getString('quran_script_type'), 'warsh');

      await _pumpReader(tester, storage);

      expect(storage.getString('quran_script_type'), 'hafs',
          reason:
              'a reading the app does not offer must not survive the guard');
    });
  });

  group('a stored Hafs reading', () {
    mockScript('hafs');

    testWidgets('is left alone', (tester) async {
      expect(storage.getString('quran_script_type'), 'hafs');

      await _pumpReader(tester, storage);

      expect(storage.getString('quran_script_type'), 'hafs');
    });
  });
}
