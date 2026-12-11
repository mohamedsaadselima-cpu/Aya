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

  testWidgets('the launch frame carries no brand art and leaves at once',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TickerMode(
          // The ticker never ticks: the handover must not depend on an
          // animation any more, because there is no animation left to run.
          enabled: false,
          child: SplashScreen(storage: storage, onThemeChanged: () {}),
        ),
      ),
    );
    expect(find.byType(SplashScreen), findsOneWidget);
    // Nothing of the old splash is painted: no wordmark, no tagline.
    expect(find.text('الندى'), findsNothing);
    expect(find.text('قطرة طمأنينة كل يوم'), findsNothing);

    // One read of storage and the home screen takes over, with no hold.
    await tester.pump();
    await tester.pump();
    expect(
      find.byType(SplashScreen),
      findsNothing,
      reason: 'the launch frame must hand over as soon as storage is read, '
          'with no timed splash in front of the home screen',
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
