import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:aya_app/services/database_service.dart';

/// Answers only what the resolver asks for; every other member is unused.
class _FakeFactory implements DatabaseFactory {
  _FakeFactory(this.path);

  final String path;

  @override
  Future<String> getDatabasesPath() async => path;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // These pin the factory choice, not just the string. On Android the path must
  // come from the app's own databases directory; the ffi factory answers
  // /.dart_tool/sqflite_common_ffi/databases there, relative to the process
  // working directory, which is what made the database fail to open on the
  // phone that reported it. A path from the working directory fails this test.
  test('on Android with no platform factory the path is the app databases dir',
      () async {
    databaseFactory = null;
    final path = await DatabaseService.resolveDatabasesPath(android: true);
    expect(path, '/data/data/com.mohamedsaad.alnada/databases');
    expect(path.contains('.dart_tool'), isFalse);
    expect(path.startsWith(Directory.current.path), isFalse);
  });

  test('on Android the registered platform factory decides the path', () async {
    final fake = _FakeFactory('/data/user/0/com.mohamedsaad.alnada/databases');
    final path = await DatabaseService.resolveDatabasesPath(
      android: true,
      platformFactory: fake,
    );
    expect(path, '/data/user/0/com.mohamedsaad.alnada/databases');
    expect(path.contains('.dart_tool'), isFalse);
  });
}
