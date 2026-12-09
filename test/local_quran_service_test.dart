import 'package:aya_app/services/local_quran_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hafs is not a bundled text file: its text is the King Fahd mushaf in the
/// database, and the reader sends it there. Asking this service for hafs used to
/// reach for assets/quran/hafs.json.gz, which exists in no ref, so the failure
/// was a missing asset rather than a clear error. These tests pin the two halves
/// of that: hafs is still the reading the app offers, and it is not a script this
/// service can load.
void main() {
  test('the reader still offers hafs', () {
    expect(LocalQuranService.offeredScripts, contains('hafs'),
        reason: 'hafs is the reading the app shows; it comes from the database');
  });

  test('hafs is not one of the scripts with a bundled text file', () {
    expect(LocalQuranService.supportedScripts, isNot(contains('hafs')),
        reason: 'hafs has no file under assets/quran, so it must not be listed '
            'as one');
    expect(LocalQuranService.supportedScripts, contains('warsh'),
        reason: 'the other readings still load from their own files');
  });

  test('asking the service for hafs fails plainly instead of looking for a file',
      () async {
    await expectLater(
      LocalQuranService.getSurahAyahs(1, 'hafs'),
      throwsA(isA<StateError>()),
      reason: 'a StateError names the problem; a missing-asset error looks like '
          'a broken build',
    );
  });
}
