import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aya_app/main.dart' as app;
import 'package:aya_app/screens/splash_screen.dart';
import 'package:aya_app/services/storage_service.dart';

/// The two startup guarantees a user feels: the splash can always leave on its
/// own, and the app is on screen before the work that used to sit in front of
/// the first frame.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    StorageService.resetForTesting();
    // Real async, outside the test's fake clock: this touches the database.
    storage = await StorageService.getInstance();
  });

  testWidgets(
      'the splash leaves on its own timeout when the animation never runs',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TickerMode(
          // The ticker never ticks. This is the exact case the safety timeout
          // exists for, and the one it could not cover while the handover also
          // required the controller's completed status.
          enabled: false,
          child: SplashScreen(storage: storage, onThemeChanged: () {}),
        ),
      ),
    );
    expect(find.byType(SplashScreen), findsOneWidget);

    // Short of the timeout: nothing has handed over yet.
    await tester.pump(const Duration(seconds: 2));
    expect(
      find.byType(SplashScreen),
      findsOneWidget,
      reason: 'the splash must not hand over before its own timeout',
    );

    // Past the three-second wall clock: the timeout hands over by itself.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(
      find.byType(SplashScreen),
      findsNothing,
      reason: 'a splash that cannot outlive its timeout must leave without the '
          'animation, or a ticker that never ticks keeps the app forever',
    );
  });

  testWidgets('the bootstrap screen shows the step and the failure',
      (tester) async {
    final status = ValueNotifier<app.BootStatus>(
      const app.BootStatus('تجهيز الإعدادات وقاعدة البيانات'),
    );
    addTearDown(status.dispose);
    await tester.pumpWidget(app.BootstrapApp(status: status));

    expect(find.byType(app.BootstrapScreen), findsOneWidget);
    expect(
      find.byType(CircularProgressIndicator),
      findsOneWidget,
      reason: 'the first screen must show that startup is running',
    );
    expect(find.text('تجهيز الإعدادات وقاعدة البيانات'), findsOneWidget);

    // A step that throws lands here, in Arabic, with the log one tap away.
    status.value = const app.BootStatus('توقف التشغيل', error: 'boom');
    await tester.pump();
    expect(find.text('تعذّر تشغيل التطبيق'), findsOneWidget);
    expect(find.text('نسخ السجل'), findsOneWidget);
  });

  test('nothing heavy runs before runApp in main()', () {
    // The startup path cannot be driven end to end in a test: main() reaches
    // plugins (documents directory, notification channels) that have no
    // implementation under flutter_test, so a driven test would hang rather
    // than assert. This is the honest form left: a guard on the order of the
    // statements in main(), which fails if the work is ever moved back in
    // front of the first frame.
    final source = File('lib/main.dart').readAsStringSync();
    final firstFrame = source.indexOf('runApp(BootstrapApp');
    expect(firstFrame, isPositive, reason: 'main must paint a screen first');
    for (final heavy in <String>[
      'ApiService.migrateCacheToFiles',
      'StorageService.getInstance',
      'DatabaseService.startQuranCheck',
      'NotificationService()',
      'runApp(AyaApp',
    ]) {
      final at = source.indexOf(heavy);
      expect(at, isPositive, reason: '$heavy should still be in main()');
      expect(
        at,
        greaterThan(firstFrame),
        reason: '$heavy must run behind the bootstrap screen, never before it',
      );
    }
  });
}
