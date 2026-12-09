import 'package:aya_app/services/azkar_data.dart';
import 'package:aya_app/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// The dhikr notifications: four a day, inside waking hours, one from each
/// time-of-day section, and a rotation that does not repeat an item before its
/// section's list is used up.
void main() {
  test('four times a day, none of them between 22:00 and 07:00', () {
    expect(NotificationService.dhikrSlotTimes.length, 4);
    for (final (hour, minute) in NotificationService.dhikrSlotTimes) {
      final minutes = hour * 60 + minute;
      expect(minutes, greaterThanOrEqualTo(7 * 60),
          reason: 'a notification before 07:00 would wake the reader');
      expect(minutes, lessThanOrEqualTo(22 * 60),
          reason: 'a notification after 22:00 would wake the reader');
    }
    // Spread across the day rather than bunched: each slot at least two hours
    // after the one before it.
    final sorted = NotificationService.dhikrSlotTimes
        .map((t) => t.$1 * 60 + t.$2)
        .toList()
      ..sort();
    for (var i = 1; i < sorted.length; i++) {
      expect(sorted[i] - sorted[i - 1], greaterThanOrEqualTo(120));
    }
  });

  test('each slot draws from a section the app already carries', () {
    for (final section in <List<AzkarItem>>[
      AzkarData.morning,
      AzkarData.daily,
      AzkarData.evening,
      AzkarData.sleepWaking,
    ]) {
      expect(section, isNotEmpty);
      for (final item in section) {
        expect(item.arabic.trim(), isNotEmpty,
            reason: '${item.id} would post an empty notification');
        expect(item.reference.trim(), isNotEmpty,
            reason: '${item.id} has no source to show when the reader opens it');
      }
    }
  });

  test('the rotation uses a section up before it repeats anything', () {
    const listLength = 5;
    var cursor = 0;
    final seen = <int>[];
    for (var i = 0; i < listLength; i++) {
      seen.add(cursor % listLength);
      cursor = NotificationService.dhikrCursorAfter(cursor, 1);
    }
    expect(seen.toSet().length, listLength,
        reason: 'the first five notifications must be five different dhikr');
    // And it starts the list again rather than running past its end.
    expect(cursor % listLength, 0);
  });
}
