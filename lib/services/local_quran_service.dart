import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import '../models/quran_models.dart';

class LocalQuranService {
  static final Map<String, List<dynamic>> _data = {};

  /// Canonical bundled Qira'ah/Riwayah scripts (all authentic KFGQPC texts).
  static const Set<String> supportedScripts = {
    'warsh',
    'qaloon',
    'shuba',
    'duri',
    'susi',
    'bazzi',
    'qunbul',
  };

  static Future<void> _loadData(String scriptType) async {
    if (_data.containsKey(scriptType)) return;
    if (!supportedScripts.contains(scriptType)) {
      throw StateError('Unsupported offline Qira\'ah script: $scriptType');
    }

    String jsonStr;
    try {
      final bytes = await rootBundle.load('assets/quran/$scriptType.json.gz');
      final rawBytes = gzip.decode(bytes.buffer.asUint8List());
      jsonStr = utf8.decode(rawBytes);
    } catch (_) {
      jsonStr = await rootBundle.loadString('assets/quran/$scriptType.json');
    }

    final decoded = json.decode(jsonStr) as List<dynamic>;
    _data[scriptType] = decoded;
  }

  static Future<List<Ayah>> getSurahAyahs(
    int surahNumber,
    String scriptType,
  ) async {
    await _loadData(scriptType);
    final dataToUse = _data[scriptType]!;

    final ayahs = <Ayah>[];
    final trailingDigits = RegExp(r'[٠-٩]+$');

    for (var i = 0; i < dataToUse.length; i++) {
      final row = dataToUse[i] as Map<String, dynamic>;
      if (row['sura_no'] != surahNumber) continue;

      String text = (row['aya_text'] as String).replaceAll(trailingDigits, '').trim();
      final globalAyahNum = (row['id'] as int?) ?? (i + 1);
      final numInSurah = row['aya_no'] as int;
      text = Ayah.cleanBasmalah(text, numInSurah, globalAyahNum);

      ayahs.add(
        Ayah(
          number: globalAyahNum,
          numberInSurah: numInSurah,
          text: text,
          translation: '',
          juz: (row['jozz'] as int?) ?? Surah.startingJuzFor(surahNumber),
          // This text carries a juz per ayah but no hizb, and a surah-wide
          // starting hizb would print the same number for every ayah. Leave
          // it at 0 so the reader shows the juz it does know instead of a
          // hizb it cannot know. Real per-ayah hizb data for this script is
          // missing.
          hizb: 0,
        ),
      );
    }
    return ayahs;
  }
}
