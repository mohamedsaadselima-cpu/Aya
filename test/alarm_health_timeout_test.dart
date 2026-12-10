import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/services/alarm_health_service.dart';

/// A native read that never answers must fail, not hang.
///
/// The adhan settings screen reads the alarm state when it opens. When the
/// platform call behind that read never came back, the read stayed open and the
/// screen stayed on its spinner. A bounded wait turns the hang into a failure
/// the screen already knows how to show.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const alarmChannel = MethodChannel('com.adhan.app/alarm');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(alarmChannel, null);
  });

  test('a read that never answers fails within the bound', () async {
    // A handler that takes the call and never answers it, which is the shape of
    // the bug: no exception, no result, nothing to catch.
    messenger.setMockMethodCallHandler(
      alarmChannel,
      (call) => Completer<Object?>().future,
    );

    final watch = Stopwatch()..start();
    await expectLater(
      AlarmHealthService.checkHealth(),
      throwsA(isA<TimeoutException>()),
    );
    watch.stop();
    expect(
      watch.elapsed,
      lessThan(const Duration(seconds: 20)),
      reason: 'the read has to give up on its own, not wait on the platform',
    );
  });

  test('the second read is bounded too', () async {
    // The first read answers; the second is the one that hangs.
    messenger.setMockMethodCallHandler(alarmChannel, (call) async {
      if (call.method == 'getScheduledAlarms') return <Object?>[];
      return Completer<Object?>().future;
    });

    await expectLater(
      AlarmHealthService.checkHealth(),
      throwsA(isA<TimeoutException>()),
    );
  });
}
