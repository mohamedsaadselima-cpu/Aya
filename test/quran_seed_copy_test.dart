import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/services/database_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The repair copies the bundled seed into the databases directory before it
/// opens it. That directory is not guaranteed to exist, and when the write
/// failed there the repair did nothing at all: silently, on every launch. On CI
/// it depended on whether another test had happened to create the directory
/// first, so the same test passed and failed on alternate runs.
///
/// This pins the write itself: a directory that has never been created, and a
/// temp name that cannot collide with another repair running at the same time.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the seed copy is written into a directory that does not exist yet',
      () async {
    final root = Directory.systemTemp.createTempSync('seed_copy');
    addTearDown(() => root.deleteSync(recursive: true));

    final dirPath = p.join(root.path, 'nothing', 'here', 'databases');
    expect(Directory(dirPath).existsSync(), isFalse,
        reason: 'the test only means something if the directory is absent');

    final bytes = Uint8List.fromList(
      File('assets/db/aya_seed.db').readAsBytesSync(),
    );
    final written = await DatabaseService.writeSeedCopy(
      bytes,
      dirPath,
      DatabaseService.seedTempName('restore'),
    );

    expect(Directory(dirPath).existsSync(), isTrue,
        reason: 'the repair creates the directory it writes into');
    expect(written.existsSync(), isTrue);
    expect(written.lengthSync(), bytes.length,
        reason: 'the whole seed is written, not a truncated copy');
    expect(p.dirname(written.path), dirPath);
  });

  test('two repairs at once cannot share one temp file', () {
    final first = DatabaseService.seedTempName('resync');
    final second = DatabaseService.seedTempName('resync');
    expect(first, isNot(second),
        reason: 'a fixed name let one repair read the file another was writing');
    expect(first, endsWith('.tmp.db'));
    expect(first, contains('resync'));
  });
}
