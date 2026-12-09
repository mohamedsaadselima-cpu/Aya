import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app has one Quran text: the King Fahd (QPC) mushaf inside
/// assets/db/aya_seed.db. A second corpus in the tree is how two printings
/// drifted apart in the first place, so this test fails the moment another one
/// appears under assets or in the seed-data folder.
///
/// The seven other readings are the app's own bundled riwayah files and the two
/// Warsh tables; they are listed here so the test can tell "already known" from
/// "new", not because they are alternate copies of the Hafs text.
const Set<String> _allowed = <String>{
  'assets/db/aya_seed.db',
  'assets/quran/bazzi.json.gz',
  'assets/quran/duri.json.gz',
  'assets/quran/qaloon.json.gz',
  'assets/quran/qunbul.json.gz',
  'assets/quran/shuba.json.gz',
  'assets/quran/susi.json.gz',
  'assets/quran/warsh.json.gz',
  'assets/quran/warsh_hafs_ayat_map.json',
  'assets/quran/warsh_hizb_quarters.json',
};

final RegExp _corpusName = RegExp(
  r'(quran|mushaf|hafs|warsh|qaloon|qunbul|shuba|duri|susi|bazzi|qira|riwayah|aya)',
  caseSensitive: false,
);

const Set<String> _corpusExtensions = <String>{
  '.json',
  '.json.gz',
  '.db',
  '.txt',
  '.csv',
};

bool _looksLikeCorpus(File file) {
  final name = file.uri.pathSegments.last.toLowerCase();
  final looksRight = _corpusExtensions.any(name.endsWith);
  return looksRight && _corpusName.hasMatch(name);
}

void main() {
  test('no second scripture corpus sits under assets or tool/seed_data', () {
    final found = <String>{};
    for (final root in const <String>['assets', 'tool/seed_data']) {
      final dir = Directory(root);
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is File && _looksLikeCorpus(entity)) {
          found.add(entity.path);
        }
      }
    }

    expect(
      found.difference(_allowed),
      isEmpty,
      reason: 'a Quran text that is not the King Fahd mushaf in '
          'assets/db/aya_seed.db must not be added to the tree: one source, or '
          'the two drift apart again',
    );
  });

  test('the files the app does ship are still there', () {
    for (final path in _allowed) {
      expect(File(path).existsSync(), isTrue, reason: '$path is missing');
    }
  });

  test('the generator that could write the seed from another text is gone', () {
    expect(File('tool/generate_seed_db.dart').existsSync(), isFalse,
        reason: 'the seed database is not generated from a JSON text any more');
    expect(File('tool/seed_data/quran_hafs.json').existsSync(), isFalse,
        reason: 'the second printing of the text must not come back');
    expect(Directory('tool/seed_data').existsSync(), isFalse,
        reason: 'the seed-data folder held only the generator inputs');
  });
}
