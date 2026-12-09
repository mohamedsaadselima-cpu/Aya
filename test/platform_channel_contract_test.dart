import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The two sides of a platform channel have to agree on the method names.
///
/// They did not: `getAlarmManagerState` was invoked on `com.adhan.app/alarm`,
/// whose Kotlin handler answered `notImplemented`, while the branch that
/// implements it sat on `com.quran.aya/system`. Dart got a
/// MissingPluginException, the adhan settings screen never finished loading,
/// and it sat on a spinner on every device. This test reads both files and
/// refuses to let the two lists drift apart again.
void main() {
  final controller = File('lib/core/adhan_native_controller.dart');
  final activity =
      File('android/app/src/main/kotlin/com/quran/aya/MainActivity.kt');

  Set<String> dartMethods(String source) {
    final pattern = RegExp(
      r"invoke(?:Method|ListMethod|MapMethod)(?:<[^>]*>)?\(\s*'([A-Za-z0-9_]+)'",
    );
    return {
      for (final m in pattern.allMatches(source)) m.group(1)!,
    };
  }

  /// The `when (call.method)` branches inside one `setMethodCallHandler` block.
  Set<String> kotlinBranches(String source, String handlerStart, String? until) {
    final start = source.indexOf(handlerStart);
    expect(start, isNot(-1), reason: '$handlerStart not found');
    final end = until == null ? source.length : source.indexOf(until, start);
    final block = source.substring(start, end == -1 ? source.length : end);
    final pattern = RegExp(r'"([A-Za-z0-9_]+)"\s*->');
    return {
      for (final m in pattern.allMatches(block)) m.group(1)!,
    };
  }

  test('every method the adhan controller calls is handled on its channel', () {
    final called = dartMethods(controller.readAsStringSync());
    expect(called, isNotEmpty);
    final handled = kotlinBranches(
      activity.readAsStringSync(),
      'adhanChannel.setMethodCallHandler',
      'mc.setMethodCallHandler',
    );
    expect(
      called.difference(handled),
      isEmpty,
      reason: 'these methods are called on com.adhan.app/alarm but no branch '
          'answers them, so Dart gets MissingPluginException',
    );
    expect(
      handled.difference(called),
      isEmpty,
      reason: 'these branches are handled but nothing calls them',
    );
  });

  test('every method the app calls on the system channel is handled there', () {
    final handled = kotlinBranches(
      activity.readAsStringSync(),
      'mc.setMethodCallHandler',
      null,
    );
    final called = <String>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      if (!source.contains("'com.quran.aya/system'")) continue;
      called.addAll(dartMethods(source));
    }
    expect(called, isNotEmpty);
    expect(
      called.difference(handled),
      isEmpty,
      reason: 'these methods are called on com.quran.aya/system but no branch '
          'answers them',
    );
  });
}
