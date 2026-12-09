import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aya_app/services/database_service.dart';
import 'package:aya_app/services/storage_service.dart';

/// The database open used to fail quietly, and the failure reached a reader's
/// phone as a LateInitializationError from a half-built StorageService.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Future<String> Function() defaultResolver;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    defaultResolver = DatabaseService.databasesPathResolver;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    DatabaseService.resetForTesting();
  });

  tearDown(() {
    DatabaseService.databasesPathResolver = defaultResolver;
    DatabaseService.resetForTesting();
    StorageService.resetForTesting();
  });

  test('a database that cannot be opened does not hand out a storage service',
      () async {
    DatabaseService.databasesPathResolver =
        () async => '/proc/aya-not-a-writable-directory';

    await expectLater(
      StorageService.getInstance(),
      throwsA(anything),
      reason: 'a service whose reading tracker was never assigned must not be '
          'handed out; that is what threw on the phone',
    );

    // And the failure is not cached as a usable instance for the next caller.
    await expectLater(StorageService.getInstance(), throwsA(anything));
  });

  test('a storage service that is handed out has its reading tracker',
      () async {
    final dir = await Directory.systemTemp.createTemp('aya_open_');
    addTearDown(() => dir.delete(recursive: true));
    DatabaseService.databasesPathResolver = () async => dir.path;

    final storage = await StorageService.getInstance();

    // The late final field that was never assigned. Reading it must not throw.
    expect(storage.readingTracker, isNotNull);
    expect(File('${dir.path}/aya_app.db').existsSync(), isTrue,
        reason: 'the database must be opened where the resolver said');
  });
}
