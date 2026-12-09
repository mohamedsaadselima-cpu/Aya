import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:aya_app/screens/settings/adhan_settings_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_theme.dart';

/// The adhan settings screen has to leave its spinner whatever its load does.
///
/// It used to clear the spinner at the end of one happy path and nowhere else,
/// so a native call that threw left the screen loading forever with nothing
/// said. The screen is pumped here with no plugin behind it, which is exactly
/// that failure: the health read throws, and the screen still has to open.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<StorageService> storage() async {
    StorageService.resetForTesting();
    SharedPreferences.setMockInitialValues({
      'db_migrated_v1': true,
      'quran_files_migrated_v1': true,
    });
    final dir = await Directory.systemTemp.createTemp('aya_adhan_settings_');
    await databaseFactoryFfi.setDatabasesPath(dir.path);
    addTearDown(() async {
      await databaseFactoryFfi.deleteDatabase('${dir.path}/aya_app.db');
      await dir.delete(recursive: true);
    });
    return StorageService.getInstance();
  }

  testWidgets(
    'the screen opens even when the alarm health read throws',
    (tester) async {
      late StorageService store;
      await tester.runAsync(() async {
        store = await storage();
      });
      // A wide surface: the test renderer has no Arabic face, so every glyph
      // is a wide box and a phone-width layout would overflow on that alone.
      await tester.binding.setSurfaceSize(const Size(1400, 3000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAyaTheme(),
          home: const AdhanSettingsScreen(),
        ),
      );
      // No pumpAndSettle: a spinner never settles. A few frames is what the
      // screen needs to finish its load and rebuild.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // Let the storage future complete off the test clock, then rebuild.
      await tester.runAsync(() => Future<void>.delayed(
            const Duration(milliseconds: 50),
          ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(
        find.byType(CircularProgressIndicator),
        findsNothing,
        reason: 'the screen must not sit on its spinner',
      );
      expect(
        find.byKey(const ValueKey('adhan_settings_retry')),
        findsNothing,
        reason: 'storage opened, so this is not the load-failure screen',
      );
      // The settings themselves are there.
      expect(find.text('الفجر'), findsWidgets);
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );

  test('no path through the load can leave the spinner up', () {
    final source = File(
      'lib/screens/settings/adhan_settings_screen.dart',
    ).readAsStringSync();

    // _initStorage: the happy path and the failure path both clear the flag.
    final init = source.indexOf('Future<void> _initStorage() async {');
    expect(init, isNot(-1), reason: '_initStorage is the load this guards');
    final initBody = source.substring(
      init,
      source.indexOf('Future<void> _loadHealthStatus()', init),
    );
    expect(
      initBody.contains('try {'),
      isTrue,
      reason: 'the load must be wrapped: an uncaught throw leaves the spinner',
    );
    expect(
      initBody.contains('} catch (e)'),
      isTrue,
      reason: 'the load needs a catch that ends the spinner',
    );
    final catchBody = initBody.substring(initBody.indexOf('} catch (e)'));
    expect(
      catchBody.contains('_loading = false'),
      isTrue,
      reason: 'the catch has to clear _loading, not only record the error',
    );
    expect(
      catchBody.contains('_loadError'),
      isTrue,
      reason: 'the catch has to say what failed',
    );

    // The health read is caught on its own, so it cannot take the screen down.
    final health = source.indexOf('Future<void> _loadHealthStatus() async {');
    final healthBody = source.substring(
      health,
      source.indexOf('@override\n  void dispose()', health),
    );
    expect(healthBody.contains('try {'), isTrue);
    expect(healthBody.contains('} catch (e)'), isTrue);
    expect(
      healthBody.contains("'unavailable': true"),
      isTrue,
      reason: 'a failed health read is reported on the card, not swallowed',
    );

    // And the failure screen offers a way back in.
    expect(
      source.contains("ValueKey('adhan_settings_retry')"),
      isTrue,
      reason: 'the failure screen needs a retry that runs the load again',
    );
  });
}
