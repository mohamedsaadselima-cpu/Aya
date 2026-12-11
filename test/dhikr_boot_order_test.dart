import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/main.dart' show initLocalNotifications;

/// The dhikr reminder top-up cancels on the notification plugin before it does
/// anything else, so it must never run before the plugin is initialized. It
/// used to run on the first frame, threw, and the error was swallowed: the
/// seven-day stock of dhikr reminders stopped being refilled with no symptom.
void main() {
  test('dhikr reminders are scheduled only after the plugin is initialized',
      () async {
    final List<String> order = <String>[];
    final List<String> logs = <String>[];

    await initLocalNotifications(
      init: () async => order.add('init'),
      scheduleDhikrReminders: () async => order.add('scheduleDhikr'),
      log: (String line) async => logs.add(line),
    );

    expect(order, <String>['init', 'scheduleDhikr']);
    expect(logs, contains('scaffold.dhikrReminders.ok'));
    expect(
      logs.any((String l) => l.startsWith('scaffold.dhikrReminders.failed')),
      isFalse,
    );
  });

  test('a failed init is logged and the plugin is not touched again', () async {
    final List<String> order = <String>[];
    final List<String> logs = <String>[];

    await initLocalNotifications(
      init: () async => throw StateError('plugin missing'),
      scheduleDhikrReminders: () async => order.add('scheduleDhikr'),
      log: (String line) async => logs.add(line),
    );

    expect(order, isEmpty);
    expect(
      logs.any((String l) => l.startsWith('main.notifications.failed')),
      isTrue,
    );
    expect(
      logs.any((String l) => l.startsWith('scaffold.dhikrReminders.ok')),
      isFalse,
    );
  });

  test('a failed top-up is logged as failed, not as called', () async {
    final List<String> logs = <String>[];

    await initLocalNotifications(
      init: () async {},
      scheduleDhikrReminders: () async => throw StateError('cancel failed'),
      log: (String line) async => logs.add(line),
    );

    expect(
      logs.any((String l) => l.startsWith('scaffold.dhikrReminders.failed')),
      isTrue,
    );
    expect(
      logs.any((String l) => l.startsWith('scaffold.dhikrReminders.ok')),
      isFalse,
    );
  });
}
