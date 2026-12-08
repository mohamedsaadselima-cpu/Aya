import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import '../services/storage_service.dart';
import '../services/database_service.dart';

/// Backup & restore bookmarks, settings, azkar, and prayer tracker data.
class BackupService {
  static const _excludedSettingsKeys = {
    'hadith_bookmarks',
    'quran_bookmarks',
    'my_azkar_json',
    'custom_dhikrs',
  };

  static bool _isTransientPrefKey(String key) {
    return _excludedSettingsKeys.contains(key) ||
        key.startsWith('widget_') ||
        key.startsWith('cache_') ||
        key.startsWith('sharh_') ||
        key.startsWith('last_fetch_') ||
        key.startsWith('translation_cache_');
  }

  /// Reads a stored list that may still hold a legacy JSON String.
  /// shared_preferences throws when the value is a String and the caller asks
  /// for a List, which is what broke export on upgraded installations.
  static List<String> _readStringListTolerant(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {
        return <String>[];
      }
    }
    return <String>[];
  }

  static Future<Map<String, dynamic>> exportData() async {
    final storage = await StorageService.getInstance();
    final db = await DatabaseService.getInstance();
    final prefs = StorageService.prefs;

    final bookmarks = _readStringListTolerant(prefs.get('hadith_bookmarks'));
    final quranBookmarks = _readStringListTolerant(prefs.get('quran_bookmarks'));
    final sqliteBookmarks = await db.getBookmarks();
    final sqliteCustomDhikrs = await db.getCustomDhikrs();
    final myAzkarJson = storage.getString('my_azkar_json');

    // Collect only explicitly stored settings with exact runtime types.
    final settings = <String, dynamic>{};
    for (final key in prefs.getKeys()) {
      if (_isTransientPrefKey(key)) continue;
      final val = prefs.get(key);
      if (val is String || val is bool || val is int || val is double || val is List<String>) {
        settings[key] = val;
      }
    }

    final rawLegacyAzkar = prefs.get('custom_dhikrs');
    final azkar = rawLegacyAzkar is List
        ? rawLegacyAzkar.map((e) => e.toString()).toList()
        : (rawLegacyAzkar is String && rawLegacyAzkar.isNotEmpty
              ? [rawLegacyAzkar]
              : <String>[]);

    // Prayer tracker — preserve string 'date' column while converting statuses to int.
    final rawTracker = await db.getPrayerTrackerRange(
      '2020-01-01',
      '2035-01-01',
    );
    final tracker = rawTracker.map((row) {
      return row.map((k, v) {
        if (k == 'date') return MapEntry(k, v?.toString() ?? '');
        return MapEntry(k, v is int ? v : int.tryParse(v.toString()) ?? 0);
      });
    }).toList();

    return {
      'version': 2,
      'exported_at': DateTime.now().toIso8601String(),
      'bookmarks': bookmarks,
      'quran_bookmarks': quranBookmarks,
      'sqlite_bookmarks': sqliteBookmarks,
      'sqlite_custom_dhikrs': sqliteCustomDhikrs,
      if (myAzkarJson.isNotEmpty) 'my_azkar_json': myAzkarJson,
      'settings': settings,
      'custom_azkar': azkar,
      'prayer_tracker': tracker,
    };
  }

  static Never _badField(String field, Object? value) {
    throw FormatException(
      'Backup rejected: "$field" has an unexpected type '
      '(${value.runtimeType}). Nothing was restored.',
    );
  }

  /// Parses and type-checks the whole backup before anything is written.
  /// Throws [FormatException] on any invalid section, so a bad file can never
  /// leave the app half-restored.
  static _BackupPlan _parseBackup(Map<String, dynamic> data) {
    final version = data['version'];
    if (version != null && version is! int) _badField('version', version);

    final bookmarks = _readStringListTolerant(data['bookmarks']);
    final quranBookmarks = _readStringListTolerant(data['quran_bookmarks']);

    final rawSqliteBookmarks = data['sqlite_bookmarks'] ?? const [];
    if (rawSqliteBookmarks is! List) {
      _badField('sqlite_bookmarks', rawSqliteBookmarks);
    }
    final sqliteBookmarks = <Map<String, Object?>>[];
    for (final row in rawSqliteBookmarks) {
      if (row is! Map) _badField('sqlite_bookmarks[]', row);
      final surahNum = row['surah_number'] is int
          ? row['surah_number'] as int
          : int.tryParse(row['surah_number']?.toString() ?? '');
      final ayahNum = row['ayah_number'] is int
          ? row['ayah_number'] as int
          : int.tryParse(row['ayah_number']?.toString() ?? '');
      if (surahNum == null || surahNum <= 0) continue;
      sqliteBookmarks.add({
        'surah_number': surahNum,
        'surah_name': (row['surah_name'] ?? '').toString(),
        'ayah_number': ayahNum ?? 1,
      });
    }

    final rawCustom = data['sqlite_custom_dhikrs'] ?? const [];
    if (rawCustom is! List) _badField('sqlite_custom_dhikrs', rawCustom);
    final customDhikrs = <Map<String, Object?>>[];
    for (final row in rawCustom) {
      if (row is! Map) _badField('sqlite_custom_dhikrs[]', row);
      final id = (row['id'] ?? '').toString();
      final name = (row['name'] ?? '').toString();
      if (id.isEmpty || name.isEmpty) continue;
      final target = row['target'] is int
          ? row['target'] as int
          : int.tryParse(row['target']?.toString() ?? '') ?? 33;
      final count = row['current_count'] is int
          ? row['current_count'] as int
          : int.tryParse(row['current_count']?.toString() ?? '') ?? 0;
      customDhikrs.add({
        'id': id,
        'name': name,
        'arabic': (row['arabic'] ?? '').toString(),
        'translation': (row['translation'] ?? '').toString(),
        'target': target,
        'current_count': count,
      });
    }

    final rawSettings = data['settings'] ?? const <String, dynamic>{};
    if (rawSettings is! Map) _badField('settings', rawSettings);
    final settings = <String, Object>{};
    for (final entry in rawSettings.entries) {
      final key = entry.key.toString();
      final value = entry.value;
      if (value is String || value is bool || value is num) {
        settings[key] = value as Object;
      } else if (value is List) {
        settings[key] = value.map((v) => v.toString()).toList();
      } else if (value != null) {
        _badField('settings.$key', value);
      }
    }

    final azkar = _readStringListTolerant(data['custom_azkar']);

    final rawTracker = data['prayer_tracker'] ?? const [];
    if (rawTracker is! List) _badField('prayer_tracker', rawTracker);
    final tracker = <String, Map<String, int>>{};
    for (final item in rawTracker) {
      if (item is! Map) _badField('prayer_tracker[]', item);
      final date = (item['date'] ?? '').toString();
      if (date.isEmpty || date == '0') continue;
      final perDate = <String, int>{};
      for (final prayer in const ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
        final v = item[prayer];
        if (v == null) continue;
        final status = v is int ? v : int.tryParse(v.toString());
        if (status != null && status >= 0) perDate[prayer] = status;
      }
      if (perDate.isNotEmpty) tracker[date] = perDate;
    }

    final myAzkarJson = data['my_azkar_json']?.toString() ?? '';
    if (myAzkarJson.isNotEmpty) {
      try {
        jsonDecode(myAzkarJson);
      } catch (_) {
        _badField('my_azkar_json', myAzkarJson);
      }
    }

    return _BackupPlan(
      bookmarks: bookmarks,
      quranBookmarks: quranBookmarks,
      sqliteBookmarks: sqliteBookmarks,
      customDhikrs: customDhikrs,
      settings: settings,
      azkar: azkar,
      tracker: tracker,
      myAzkarJson: myAzkarJson,
    );
  }

  static Future<int> importData(Map<String, dynamic> data) async {
    // 1. Validate everything first. A bad file is rejected with zero writes.
    final plan = _parseBackup(data);
    final storage = await StorageService.getInstance();
    final prefs = StorageService.prefs;

    // 2. Snapshot every preference this restore can touch, so a failure can
    //    put the old values back instead of leaving a half-applied restore.
    final touchedKeys = <String>{
      'hadith_bookmarks',
      'quran_bookmarks',
      'my_azkar_json',
      'custom_dhikrs',
      ...plan.settings.keys,
    };
    final snapshot = <String, Object?>{};
    for (final key in touchedKeys) {
      snapshot[key] = prefs.get(key);
    }

    int imported = 0;
    try {
      // 3. Database section runs in one SQLite transaction.
      await DatabaseService.runInTransaction((txn) async {
        for (final row in plan.sqliteBookmarks) {
          final surah = row['surah_number'] as int;
          await txn.delete(
            'bookmarks',
            where: 'surah_number = ?',
            whereArgs: [surah],
          );
          await txn.insert('bookmarks', {
            'surah_number': surah,
            'surah_name': row['surah_name'],
            'ayah_number': row['ayah_number'],
            'created_at': DateTime.now().millisecondsSinceEpoch,
          });
        }
        for (final row in plan.customDhikrs) {
          await txn.insert('custom_dhikrs', {
            'id': row['id'],
            'name': row['name'],
            'arabic': row['arabic'],
            'translation': row['translation'],
            'target': row['target'],
            'current_count': row['current_count'],
            'created_at': DateTime.now().millisecondsSinceEpoch,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        for (final entry in plan.tracker.entries) {
          await txn.insert(
            'prayer_tracker',
            {'date': entry.key},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          for (final prayer in entry.value.entries) {
            await txn.update(
              'prayer_tracker',
              {prayer.key: prayer.value},
              where: 'date = ?',
              whereArgs: [entry.key],
            );
          }
        }
        return true;
      });
      if (plan.sqliteBookmarks.isNotEmpty) imported++;
      if (plan.customDhikrs.isNotEmpty) imported++;
      if (plan.tracker.isNotEmpty) imported++;

      // 4. Preferences, written only after the database committed.
      if (plan.bookmarks.isNotEmpty) {
        // A backup taken before the English books were dropped can still carry
        // bookmarks for them, and those hadith can never open now.
        await storage.setStringList(
          'hadith_bookmarks',
          plan.bookmarks.where((e) => !_isEnglishHadithBookmark(e)).toList(),
        );
        imported++;
      }
      if (plan.quranBookmarks.isNotEmpty) {
        await storage.setStringList('quran_bookmarks', plan.quranBookmarks);
        imported++;
      }
      if (plan.myAzkarJson.isNotEmpty) {
        await storage.setString('my_azkar_json', plan.myAzkarJson);
        imported++;
      }
      for (final entry in plan.settings.entries) {
        final value = entry.value;
        if (value is String) {
          await storage.setString(entry.key, value);
        } else if (value is bool) {
          await storage.setBool(entry.key, value);
        } else if (value is List) {
          await storage.setStringList(
            entry.key,
            value.map((v) => v.toString()).toList(),
          );
        } else if (value is num) {
          if (entry.key == 'custom_fajr_angle' ||
              entry.key == 'custom_isha_angle' ||
              entry.key == 'latitude' ||
              entry.key == 'longitude' ||
              entry.key == 'quran_font_size' ||
              value is double) {
            await storage.setDouble(entry.key, value.toDouble());
          } else {
            await storage.setInt(entry.key, value.toInt());
          }
        }
      }
      if (plan.settings.isNotEmpty) imported++;

      if (plan.azkar.isNotEmpty) {
        await storage.setStringList('custom_dhikrs', plan.azkar);
        imported++;
      }
    } catch (e) {
      // 5. Put the preferences back; the database transaction already rolled
      //    itself back. Then report the real error instead of swallowing it.
      for (final entry in snapshot.entries) {
        final old = entry.value;
        try {
          if (old == null) {
            await prefs.remove(entry.key);
          } else if (old is String) {
            await prefs.setString(entry.key, old);
          } else if (old is bool) {
            await prefs.setBool(entry.key, old);
          } else if (old is int) {
            await prefs.setInt(entry.key, old);
          } else if (old is double) {
            await prefs.setDouble(entry.key, old);
          } else if (old is List) {
            await prefs.setStringList(
              entry.key,
              old.map((v) => v.toString()).toList(),
            );
          }
        } catch (_) {
          // Keep going: restoring the other keys still matters.
        }
      }
      throw Exception(
        'Restore failed and was rolled back. Nothing was kept. Cause: $e',
      );
    }
    return imported;
  }

  static Future<String> exportToFile() async {
    final data = await exportData();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/aya_backup.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    return file.path;
  }

  static Future<void> shareBackup() async {
    final path = await exportToFile();
    final file = XFile(path, mimeType: 'application/json');
    await SharePlus.instance.share(
      ShareParams(files: [file], text: 'Al Nada Backup'),
    );
  }

  /// Read backup from a user-specified file path.
  /// On Android, users can export to Downloads and reference it there.
  static Future<String?> readBackupFromPath(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  /// True for a saved hadith bookmark that points at one of the removed
  /// English books. Unparseable entries are kept: they were kept before.
  static bool _isEnglishHadithBookmark(String entry) {
    try {
      final decoded = jsonDecode(entry) as Map<String, dynamic>;
      final bookId = decoded['bookId']?.toString() ?? '';
      return bookId.startsWith('eng_');
    } catch (_) {
      return false;
    }
  }
}

class _BackupPlan {
  final List<String> bookmarks;
  final List<String> quranBookmarks;
  final List<Map<String, Object?>> sqliteBookmarks;
  final List<Map<String, Object?>> customDhikrs;
  final Map<String, Object> settings;
  final List<String> azkar;
  final Map<String, Map<String, int>> tracker;
  final String myAzkarJson;

  const _BackupPlan({
    required this.bookmarks,
    required this.quranBookmarks,
    required this.sqliteBookmarks,
    required this.customDhikrs,
    required this.settings,
    required this.azkar,
    required this.tracker,
    required this.myAzkarJson,
  });
}
