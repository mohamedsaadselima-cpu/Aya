import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/services/azkar_counters.dart';

class _MemoryPrefs implements AzkarCounterPrefs {
  final Map<String, String> values = <String, String>{};

  @override
  String getString(String key) => values[key] ?? '';

  @override
  void setString(String key, String value) => values[key] = value;
}

void main() {
  late _MemoryPrefs prefs;
  late AzkarCounterStore store;

  setUp(() {
    prefs = _MemoryPrefs();
    store = AzkarCounterStore.withPrefs(prefs);
  });

  test('a daily counter runs to its target and says it was done today', () {
    final counter = azkarCounters['tahlil_daily']!;
    final today = DateTime(2026, 12, 9, 9);
    final token = azkarPeriodToken(counter.period, today);

    expect(store.remaining(counter, token), <int>[100]);
    expect(store.completion(counter, token), isNull);

    for (var i = 0; i < 99; i++) {
      store.tap(counter, token, 0);
    }
    expect(store.isDone(counter, token), isFalse);
    expect(store.completion(counter, token), isNull);

    store.tap(counter, token, 0);
    expect(store.isDone(counter, token), isTrue);
    expect(store.completion(counter, token), 'تمّ اليوم');
  });

  test('the next day the counter opens reset', () {
    final counter = azkarCounters['istighfar_daily']!;
    final today = azkarPeriodToken(counter.period, DateTime(2026, 12, 9, 9));
    for (var i = 0; i < 100; i++) {
      store.tap(counter, today, 0);
    }
    expect(store.isDone(counter, today), isTrue);

    final tomorrow =
        azkarPeriodToken(counter.period, DateTime(2026, 12, 10, 9));
    expect(store.isDone(counter, tomorrow), isFalse);
    expect(store.remaining(counter, tomorrow), <int>[100]);
    expect(store.completion(counter, tomorrow), isNull);
  });

  test('the morning and evening hundreds are two separate counters', () {
    final morning = azkarCounters['subhan_morning']!;
    final evening = azkarCounters['subhan_evening']!;
    final day = DateTime(2026, 12, 9, 7);
    final morningToken = azkarPeriodToken(morning.period, day);
    final eveningToken = azkarPeriodToken(evening.period, day);

    for (var i = 0; i < 100; i++) {
      store.tap(morning, morningToken, 0);
    }

    // The morning card reports the morning, and the evening card claims
    // nothing, whichever section the reader is looking at.
    expect(store.completion(morning, morningToken), 'تمّ في أذكار الصباح');
    expect(store.completion(evening, eveningToken), isNull);
    expect(store.isDone(evening, eveningToken), isFalse);
  });

  test('the tahlil card shares one daily counter across both sections', () {
    final counter = azkarCounters['tahlil_daily']!;
    final token = azkarPeriodToken(counter.period, DateTime(2026, 12, 9, 20));

    for (var i = 0; i < 60; i++) {
      store.tap(counter, token, 0);
    }
    // The same counter answers for m19 and for e19.
    expect(azkarCounterForItem['m19'], azkarCounterForItem['e19']);
    expect(store.remaining(counter, token), <int>[40]);
  });

  test('the after-prayer closing is done only at 33 and 33 and 33 and 1',
      () {
    final counter = azkarCounters['after_prayer']!;
    final token = azkarPeriodToken(
      counter.period,
      DateTime(2026, 12, 9, 20),
      prayerName: 'المغرب',
    );

    expect(store.remaining(counter, token), <int>[33, 33, 33, 1]);
    for (var i = 0; i < 33; i++) {
      store.tap(counter, token, 0);
      store.tap(counter, token, 1);
      store.tap(counter, token, 2);
    }
    // The three thirties are in. The tahlil that completes them is not.
    expect(store.isDone(counter, token), isFalse);
    expect(store.remaining(counter, token), <int>[0, 0, 0, 1]);

    store.tap(counter, token, 3, completion: 'تمّ بعد صلاة المغرب');
    expect(store.isDone(counter, token), isTrue);
    expect(store.completion(counter, token), 'تمّ بعد صلاة المغرب');

    // The next prayer starts it again.
    final next = azkarPeriodToken(
      counter.period,
      DateTime(2026, 12, 9, 22),
      prayerName: 'العشاء',
    );
    expect(store.isDone(counter, next), isFalse);
    expect(store.remaining(counter, next), <int>[33, 33, 33, 1]);
  });

  test('reset puts a counter back for its period', () {
    final counter = azkarCounters['tahlil_daily']!;
    final token = azkarPeriodToken(counter.period, DateTime(2026, 12, 9, 9));
    store.tap(counter, token, 0);
    store.reset(counter, token);
    expect(store.remaining(counter, token), <int>[100]);
    expect(store.completion(counter, token), isNull);
  });

  test('the two merit items carry no counter', () {
    expect(azkarCounterForItem.containsKey('ft7'), isFalse);
    expect(azkarCounterForItem.containsKey('ft8'), isFalse);
  });
}
