import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/services/azkar_data.dart';

/// Every tab in the adhkar strip says how many dhikr its section holds.
///
/// The strip used to say how many of a section's targetable cards were done
/// today, so a section of eighteen cards read «0/1» and the reader took it for
/// the section's size. The labels are read from the screen's source here, and
/// the numbers they show are checked against the lists themselves.
void main() {
  final source = File('lib/screens/azkar_screen.dart').readAsStringSync();

  test('no tab carries a done-of-target figure any more', () {
    expect(
      source.contains('_getTabProgress'),
      isFalse,
      reason: 'the progress badge is gone; a tab says how many dhikr it holds',
    );
    expect(
      source.contains(r'$completed/$total'),
      isFalse,
      reason: 'no tab may print a fraction of finished targets',
    );
  });

  test('every tab in the strip carries a figure', () {
    // Nineteen matches: the method's own definition plus the eighteen tabs.
    final calls = RegExp(r'_azkarTab\(')
        .allMatches(source)
        .where((m) => !source.substring(m.start, m.start + 40).contains('({'))
        .toList();
    expect(calls.length, 18, reason: 'the strip has eighteen tabs');
    for (final call in calls) {
      final slice = source.substring(
        call.start,
        call.start + 320 < source.length ? call.start + 320 : source.length,
      );
      expect(
        slice.contains('badge:'),
        isTrue,
        reason: 'a tab with no badge shows no number',
      );
    }
  });

  test('the figures are the sections themselves', () {
    // What each tab now says, pinned so a change in the corpus is visible.
    expect(AzkarData.morning.length, 23);
    expect(AzkarData.evening.length, 22);
    expect(AzkarData.prePrayer.length, 11);
    expect(AzkarData.postPrayer.length, 11);
    expect(AzkarData.salahSpecific.length, 49);
    expect(AzkarData.daily.length, 64);
    expect(AzkarData.sleepAzkar.length, 15);
    expect(AzkarData.wakingAzkar.length, 4);
    expect(NamesOfAllahData.names.length, 99);
    expect(AzkarData.forgivenessTawbah.length, 18);
    expect(AzkarData.calamityDistress.length, 27);
    expect(AzkarData.protectionRuqyah.length, 9);
    expect(AzkarData.illnessVisiting.length, 7);
    expect(AzkarData.rainIstisqa.length, 9);
    expect(AzkarData.parentsDuas.length, 12);
    expect(AzkarData.maqabir.length, 4);
    expect(AzkarData.ramadanDuas.length, 5);
  });

  test('each tab shows its own list\'s length', () {
    for (final entry in <String, List<AzkarItem>>{
      'AzkarData.morning': AzkarData.morning,
      'AzkarData.evening': AzkarData.evening,
      'AzkarData.prePrayer': AzkarData.prePrayer,
      'AzkarData.postPrayer': AzkarData.postPrayer,
      'AzkarData.salahSpecific': AzkarData.salahSpecific,
      'AzkarData.daily': AzkarData.daily,
      'AzkarData.sleepAzkar': AzkarData.sleepAzkar,
      'AzkarData.wakingAzkar': AzkarData.wakingAzkar,
      'AzkarData.forgivenessTawbah': AzkarData.forgivenessTawbah,
      'AzkarData.calamityDistress': AzkarData.calamityDistress,
      'AzkarData.protectionRuqyah': AzkarData.protectionRuqyah,
      'AzkarData.illnessVisiting': AzkarData.illnessVisiting,
      'AzkarData.rainIstisqa': AzkarData.rainIstisqa,
      'AzkarData.parentsDuas': AzkarData.parentsDuas,
      'AzkarData.maqabir': AzkarData.maqabir,
      'AzkarData.ramadanDuas': AzkarData.ramadanDuas,
    }.entries) {
      expect(
        source.contains('badge: _sectionCount(${entry.key})'),
        isTrue,
        reason: '${entry.key} must show its own length, not another figure',
      );
    }
    expect(
      source.contains("badge: '\${NamesOfAllahData.names.length}'"),
      isTrue,
      reason: 'the names tab counts the names it lists',
    );
  });
}
