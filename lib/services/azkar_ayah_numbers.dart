/// What each end-of-ayah mark in the adhkar draws, and which mushaf row the
/// passage in front of it quotes.
///
/// Keyed by AzkarItem id, one entry per U+06DD mark in that item's `arabic`
/// string, in order: a mark ends the passage listed for it. Both lists were
/// derived by matching those passages against the ayahs table in
/// assets/db/aya_seed.db; no number here was typed by hand, and the stored
/// adhkar text is not touched by any of it.
///
/// [kAzkarAyahNumbers] is what the ornament draws: the ayah number, or null
/// where the mark closes a du'a or a parenthetical rather than an ayah, so the
/// display puts a plain divider there instead of a number it cannot source.
///
/// [kAzkarAyahSources] is the row each passage quotes, as `surah:ayah`. It is
/// filled in for a mark whose ornament shows no number too: the passage still
/// quotes that ayah, the mark just does not end it.
///
/// Regenerate both if a marked passage in azkar_data.dart changes. The test
/// `azkar_quran_text_matches_seed_test.dart` fails if the two drift apart.
library;

const Map<String, List<int?>> kAzkarAyahNumbers = <String, List<int?>>{
  'm2': <int?>[1, 2, 3, 1, 2, 3, 4, 1, 2, 3, 4, 5],
  'e2': <int?>[1, 2, 3, 1, 2, 3, 4, 1, 2, 3, 4, 5],
  'p8': <int?>[1, 2, 3, 1, 2, 3, 4, 1, 2, 3, 4, 5],
  'd41': <int?>[null],
  'd42': <int?>[null],
  'sw4': <int?>[190, 191, 192, 193, 194, 195, 196, 197, 198, 199],
  'sw5': <int?>[1, 2, 3, 1, 2, 3, 4, 1, 2, 3, 4, 5],
  'sw7': <int?>[285],
  'pr5': <int?>[97],
};

const Map<String, List<String?>> kAzkarAyahSources = <String, List<String?>>{
  'm2': <String?>['112:1', '112:2', '112:3', '113:1', '113:2', '113:3', '113:4', '114:1', '114:2', '114:3', '114:4', '114:5'],
  'e2': <String?>['112:1', '112:2', '112:3', '113:1', '113:2', '113:3', '113:4', '114:1', '114:2', '114:3', '114:4', '114:5'],
  'p8': <String?>['112:1', '112:2', '112:3', '113:1', '113:2', '113:3', '113:4', '114:1', '114:2', '114:3', '114:4', '114:5'],
  'd41': <String?>['43:13'],
  'd42': <String?>['43:13'],
  'sw4': <String?>['3:190', '3:191', '3:192', '3:193', '3:194', '3:195', '3:196', '3:197', '3:198', '3:199'],
  'sw5': <String?>['112:1', '112:2', '112:3', '113:1', '113:2', '113:3', '113:4', '114:1', '114:2', '114:3', '114:4', '114:5'],
  'sw7': <String?>['2:285'],
  'pr5': <String?>['23:97'],
};
