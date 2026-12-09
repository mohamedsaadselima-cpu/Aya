import 'dart:convert';

import 'storage_service.dart';

/// The period a counter belongs to. A counter only ever counts inside the
/// period it names, and the period it was completed in is what the card
/// reports afterwards, whatever section the reader is looking at.
enum AzkarPeriod { daily, morning, evening, prayer }

/// One counter, with one or more sub-counters. The after-prayer closing is
/// four of them, 33 and 33 and 33 and then the tahlil that completes them, and
/// it is only done when all four are. The tahlil-and-du'a card is two, three
/// and then the du'a once, and it is only done when both are.
class AzkarCounter {
  final String id;
  final AzkarPeriod period;

  /// How many taps each sub-counter needs.
  final List<int> targets;

  /// A short name for each sub-counter, empty for a single one.
  final List<String> labels;

  /// What the card says once it is done, as a whole phrase.
  final String completion;

  const AzkarCounter({
    required this.id,
    required this.period,
    required this.targets,
    this.labels = const <String>[],
    required this.completion,
  });
}

/// The four counting rows the adhkar corpus carries, by counter id.
const Map<String, AzkarCounter> azkarCounters = <String, AzkarCounter>{
  'tahlil_daily': AzkarCounter(
    id: 'tahlil_daily',
    period: AzkarPeriod.daily,
    targets: <int>[100],
    completion: 'تمّ اليوم',
  ),
  'istighfar_daily': AzkarCounter(
    id: 'istighfar_daily',
    period: AzkarPeriod.daily,
    targets: <int>[100],
    completion: 'تمّ اليوم',
  ),
  'subhan_morning': AzkarCounter(
    id: 'subhan_morning',
    period: AzkarPeriod.morning,
    targets: <int>[100],
    completion: 'تمّ في أذكار الصباح',
  ),
  'subhan_evening': AzkarCounter(
    id: 'subhan_evening',
    period: AzkarPeriod.evening,
    targets: <int>[100],
    completion: 'تمّ في أذكار المساء',
  ),
  'after_prayer_tahlil_dua': AzkarCounter(
    id: 'after_prayer_tahlil_dua',
    period: AzkarPeriod.prayer,
    targets: <int>[3, 1],
    labels: <String>['التهليل', 'الدعاء'],
    completion: 'تمّ بعد الصلاة',
  ),
  'after_prayer': AzkarCounter(
    id: 'after_prayer',
    period: AzkarPeriod.prayer,
    targets: <int>[33, 33, 33, 1],
    labels: <String>['التسبيح', 'الحمد', 'التكبير', 'التهليل'],
    completion: 'تمّ بعد الصلاة',
  ),
};

/// Which card drives which counter. The two merit items carry none, and the
/// tahlil and istighfar cards share one daily counter each because the day's
/// hundred is one practice, not two.
const Map<String, String> azkarCounterForItem = <String, String>{
  'm19': 'tahlil_daily',
  'e19': 'tahlil_daily',
  'm22': 'istighfar_daily',
  'e21': 'istighfar_daily',
  'm17': 'subhan_morning',
  'e17': 'subhan_evening',
  'p2': 'after_prayer_tahlil_dua',
  'p5': 'after_prayer',
};

/// Cards that state a merit rather than ask for a practice. They carry no
/// counter, so they are not work the reader owes and they stay out of the
/// tab's progress count.
const Set<String> azkarMeritItems = <String>{
  'd53',
  'd55',
  'd56',
  'd57',
  'd58',
  'd60',
  'pr9',
  'ft1',
  'ft2',
  'ft3',
  'ft7',
  'ft8',
  'ft12',
  'ft20',
  'iv3',
  'cl26',
};

/// The number a card's note states, or null when it states none.
///
/// The count pill and the tap target both read this, never the stored per-card
/// int: the note is what the source says, and a note reading «بلا عدد محدد»
/// must put no number on screen and ask for no target.
int? azkarNoteCount(String howMany) {
  final note = howMany.trim();
  if (note.isEmpty || note.startsWith('بلا عدد محدد')) return null;
  final first = note.split(RegExp(r'[\s،,]')).first;
  switch (first) {
    case 'مرة':
      return 1;
    case 'مرتين':
      return 2;
    case 'ثلاث':
      return 3;
    case 'أربع':
      return 4;
    case 'سبع':
      return 7;
    case 'عشر':
      return 10;
    case 'مائة':
      return 100;
  }
  return null;
}

/// Cards whose note names a number but which carry no counter at all, so the
/// pill stays off and nothing counts: iv7 is a ruqya said when pain comes, not
/// a practice with a fixed count in a period.
const Set<String> azkarQuietCountItems = <String>{'iv7'};

/// The period a counter is counting in right now, as an opaque token. When the
/// token changes, the counter starts again: a new day for the daily, morning
/// and evening counters, a new prayer for the after-prayer one.
String azkarPeriodToken(
  AzkarPeriod period,
  DateTime now, {
  String? prayerName,
}) {
  final day =
      '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
  switch (period) {
    case AzkarPeriod.daily:
    case AzkarPeriod.morning:
    case AzkarPeriod.evening:
      return 'd:$day';
    case AzkarPeriod.prayer:
      return 'p:$day:${prayerName ?? ''}';
  }
}

class _CounterState {
  String token;
  List<int> left;
  String? completion;

  _CounterState(this.token, this.left, this.completion);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'token': token,
        'left': left,
        'completion': completion,
      };

  static _CounterState fromJson(Map<String, dynamic> json) => _CounterState(
        json['token'] as String? ?? '',
        (json['left'] as List?)?.map((e) => e as int).toList() ?? <int>[],
        json['completion'] as String?,
      );
}

/// Counters that remember which period they were counted in.
///
/// The state is one JSON map in preferences, keyed by counter id. Reading a
/// counter in a new period returns it fresh and forgets the old period, so the
/// list opens reset the next day without any timer or background work.
/// The two calls a counter store needs. A test can hand in its own without
/// opening the app's storage.
abstract class AzkarCounterPrefs {
  String getString(String key);
  void setString(String key, String value);
}

class _StoragePrefs implements AzkarCounterPrefs {
  final StorageService storage;
  _StoragePrefs(this.storage);

  @override
  String getString(String key) => storage.getString(key);

  @override
  void setString(String key, String value) => storage.setString(key, value);
}

class AzkarCounterStore {
  static const String _prefsKey = 'azkar_counters_v1';

  final AzkarCounterPrefs prefs;
  final Map<String, _CounterState> _states;

  AzkarCounterStore(StorageService storage)
      : this.withPrefs(_StoragePrefs(storage));

  AzkarCounterStore.withPrefs(this.prefs) : _states = _read(prefs);

  static Map<String, _CounterState> _read(AzkarCounterPrefs prefs) {
    final raw = prefs.getString(_prefsKey);
    if (raw.isEmpty) return <String, _CounterState>{};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(
          key,
          _CounterState.fromJson(value as Map<String, dynamic>),
        ),
      );
    } catch (_) {
      return <String, _CounterState>{};
    }
  }

  void _save() {
    prefs.setString(
      _prefsKey,
      jsonEncode(_states.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  _CounterState _stateFor(AzkarCounter counter, String token) {
    final existing = _states[counter.id];
    if (existing != null && existing.token == token) return existing;
    final fresh = _CounterState(token, List<int>.from(counter.targets), null);
    _states[counter.id] = fresh;
    return fresh;
  }

  /// What is left on each sub-counter.
  List<int> remaining(AzkarCounter counter, String token) =>
      List<int>.unmodifiable(_stateFor(counter, token).left);

  bool isDone(AzkarCounter counter, String token) =>
      _stateFor(counter, token).left.every((value) => value <= 0);

  /// The phrase the card shows once it is done, or null while it is not.
  String? completion(AzkarCounter counter, String token) {
    final state = _stateFor(counter, token);
    if (!state.left.every((value) => value <= 0)) return null;
    return state.completion ?? counter.completion;
  }

  /// One tap on a sub-counter. [completion] is the phrase to remember if this
  /// tap finishes the counter.
  void tap(
    AzkarCounter counter,
    String token,
    int index, {
    String? completion,
  }) {
    final state = _stateFor(counter, token);
    if (index < 0 || index >= state.left.length) return;
    if (state.left[index] <= 0) return;
    state.left[index] = state.left[index] - 1;
    if (state.left.every((value) => value <= 0)) {
      state.completion = completion ?? counter.completion;
    }
    _save();
  }

  /// Puts one counter back to its full count for this period.
  void reset(AzkarCounter counter, String token) {
    _states[counter.id] = _CounterState(
      token,
      List<int>.from(counter.targets),
      null,
    );
    _save();
  }
}
