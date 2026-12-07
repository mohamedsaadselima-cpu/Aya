import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'util/ar.dart';

/// All bookings live on the device. No backend, no accounts.
class BookingsRepo extends ChangeNotifier {
  BookingsRepo(this._prefs) {
    _read();
  }

  static const String _key = 'bookings_v1';
  static const String _seedKey = 'seeded_v1';

  final SharedPreferences _prefs;
  List<Booking> _items = [];

  List<Booking> get all => List.unmodifiable(_items);

  void _read() {
    final raw = _prefs.getString(_key);
    if (raw != null) {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      _items = list.map(Booking.fromJson).toList();
    }
    if (!(_prefs.getBool(_seedKey) ?? false)) {
      _seedSamples();
    }
  }

  Future<void> _write() async {
    await _prefs.setString(_key, jsonEncode(_items.map((b) => b.toJson()).toList()));
  }

  /// Sample bookings so the shop dashboard opens on a realistic day.
  void _seedSamples() {
    final today = dayOnly(DateTime.now());
    final now = DateTime.now();
    final samples = <Booking>[
      _sample('أحمد سيد', 'تويوتا كورولا', 'ceramic', today, 540, BStatus.pending, 4300, now, 4821),
      _sample('منى فتحي', 'هيونداي إلنترا', 'paint', today, 810, BStatus.delivered, 2400, now, 4822),
      _sample('كريم عبد الله', 'كيا سيراتو', 'polish', today, 720, BStatus.working, 900, now, 4823),
      _sample('سلمى حسن', 'نيسان صني', 'scratch', today, 810, BStatus.delivered, 600, now, 4824),
      _sample('محمود رجب', 'سكودا أوكتافيا', 'ceramic', today, 900, BStatus.pending, 4300, now, 4825),
    ];
    _items = [...samples];
    _prefs.setBool(_seedKey, true);
    _write();
  }

  Booking _sample(String name, String car, String service, DateTime day, int slot, BStatus status, int price,
      DateTime now, int number) {
    return Booking(
      id: 'sample-$number',
      number: number,
      serviceId: service,
      day: day,
      slot: slot,
      createdAt: now,
      price: price,
      status: status,
      customerName: name,
      carModel: car,
      sample: true,
    );
  }

  Future<Booking> create({
    required Service service,
    required DateTime day,
    required int slot,
    required String notes,
    required List<String> photos,
  }) async {
    final booking = Booking(
      id: 'b-${DateTime.now().microsecondsSinceEpoch}',
      number: _nextNumber(),
      serviceId: service.id,
      day: dayOnly(day),
      slot: slot,
      createdAt: DateTime.now(),
      price: service.fromPrice,
      notes: notes,
      photos: photos,
    );
    _items = [..._items, booking];
    await _write();
    notifyListeners();
    return booking;
  }

  Future<void> setStatus(String id, BStatus status) async {
    _items = _items.map((b) => b.id == id ? b.copyWith(status: status) : b).toList();
    await _write();
    notifyListeners();
  }

  /// Four digit booking number, unique among the stored bookings.
  int _nextNumber() {
    final used = _items.map((b) => b.number).toSet();
    final rnd = Random();
    for (var i = 0; i < 200; i++) {
      final n = 1000 + rnd.nextInt(9000);
      if (!used.contains(n)) return n;
    }
    return 1000 + _items.length;
  }

  List<Booking> forDay(DateTime day) {
    final list = _items.where((b) => sameDay(b.day, day)).toList()
      ..sort((a, b) => a.slot.compareTo(b.slot));
    return list;
  }

  bool slotTaken(DateTime day, int slot) =>
      _items.any((b) => sameDay(b.day, day) && b.slot == slot && b.status != BStatus.delivered);

  int freeSlotsOn(DateTime day) {
    final all = [...kMorningSlots, ...kAfternoonSlots];
    return all.where((s) => !s.blockedByShop && !slotTaken(day, s.minutes)).length;
  }

  /// Next day+slot that is actually free, starting from [from].
  (DateTime, int)? nextFree(DateTime from) {
    for (var d = 0; d < 14; d++) {
      final day = dayOnly(from).add(Duration(days: d));
      final slots = [...kMorningSlots, ...kAfternoonSlots];
      for (final s in slots) {
        if (s.blockedByShop) continue;
        if (!slotTaken(day, s.minutes)) return (day, s.minutes);
      }
    }
    return null;
  }
}
