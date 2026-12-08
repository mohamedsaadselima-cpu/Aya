import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/prayer_models.dart';
import '../models/quran_models.dart';
import 'settings/settings_screen.dart';
import 'azkar_screen.dart';
import 'quran_screen.dart';
import '../widgets/aya_next_prayer_card.dart';
import '../theme/aya_design.dart';
import 'dart:math' as math;
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../widgets/grid_service_card.dart';
import '../widgets/share_card_dialog.dart';
import '../utils/text_helpers.dart';
import '../services/notification_service.dart';
import 'qibla_screen.dart';
import '../services/quran_verses.dart';
import '../services/offline_prayer_service.dart';
import 'salah_guide_screen.dart';

class DashboardScreen extends StatefulWidget {
  final StorageService storage;
  final Function(int, {int? subTab}) onTabChange;
  final VoidCallback onContinueReading;

  const DashboardScreen({
    super.key,
    required this.storage,
    required this.onTabChange,
    required this.onContinueReading,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  PrayerTimeData? _prayerData;
  bool _isLoading = true;
  bool _hasError = false;
  String _nextPrayerName = '-';
  final ValueNotifier<Duration> _nextPrayerCountdown = ValueNotifier(
    Duration.zero,
  );
  DateTime? _nextPrayerTime;
  String? _tomorrowFajr;
  Timer? _timer;

  /// What the home-screen widget was last synced with, so a minute that shows
  /// nothing new does no writes and no native widget sync.
  String? _lastWidgetSyncKey;
  Map<String, dynamic>? _lastLoadedLocation;
  int? _lastLoadedCalcMethod;
  int? _lastLoadedAsrMethod;
  double? _lastLoadedFajrAngle;
  double? _lastLoadedIshaAngle;
  String? _lastLoadedOffsets;
  late Future<List<Map<String, dynamic>>> _bookmarksFuture;
  late PredefinedVerse _randomVerse;

  String _readOffsetsKey() => [
    'fajr',
    'sunrise',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ].map((p) => widget.storage.getInt('${p}_offset', defaultValue: 0)).join(':');

  void _refreshBookmarks() {
    _bookmarksFuture = widget.storage.getBookmarks();
  }

  /// The verses the home-screen widget rotates through, as surah, ayah and
  /// optionally the last ayah of a two-ayah passage. The text itself is read
  /// from the mushaf database when the widget is written, so the widget can
  /// never carry a second spelling of the Quran.
  static const List<List<int>> _versePresets = [
    [2, 255],
    [94, 6],
    [13, 28],
    [20, 114],
    [33, 56],
    [40, 60],
    [52, 48],
    [65, 2, 3],
  ];

  static const List<String> _dhikrPresets = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ',
    'لَا إِلَٰهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
    'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
  ];

  static const List<Map<String, String>> _hadithPresets = [
    {
      'text': 'إنما الأعمال بالنيات، وإنما لكل امرئ ما نوى',
      'ref': 'رواه البخاري ومسلم',
    },
    {'text': 'الطهور شطر الإيمان، والحمد لله تملأ الميزان', 'ref': 'رواه مسلم'},
    {
      'text': 'اتق الله حيثما كنت، وأتبع السيئة الحسنة تمحها',
      'ref': 'رواه الترمذي',
    },
    {'text': 'يسروا ولا تعسروا، وبشروا ولا تنفروا', 'ref': 'رواه البخاري'},
    {
      'text': 'من سلك طريقًا يلتمس فيه علمًا، سهل الله له به طريقًا إلى الجنة',
      'ref': 'رواه مسلم',
    },
    {'text': 'الدين النصيحة', 'ref': 'رواه مسلم'},
    {
      'text': 'من كان يؤمن بالله واليوم الآخر فليقل خيرًا أو ليصمت',
      'ref': 'رواه البخاري ومسلم',
    },
    {'text': 'تبسمك في وجه أخيك لك صدقة', 'ref': 'رواه الترمذي'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final randIndex =
        (DateTime.now().microsecondsSinceEpoch) % QuranVersesData.verses.length;
    _randomVerse = QuranVersesData.verses[randIndex];
    QuranVersesData.hydrateArabic().then((_) {
      if (mounted) setState(() {});
    });
    _refreshBookmarks();
    _loadPrayerTimes();
    _startCountdownTimer();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refreshBookmarks();
    final location = widget.storage.getLocation();
    final method = widget.storage.getInt('calc_method', defaultValue: 0);
    final school = widget.storage.getInt('asr_method', defaultValue: 0);
    final fajrAngle = widget.storage.getDouble(
      'custom_fajr_angle',
      defaultValue: 18.0,
    );
    final ishaAngle = widget.storage.getDouble(
      'custom_isha_angle',
      defaultValue: 17.0,
    );
    final offsetsKey = _readOffsetsKey();

    if (_lastLoadedLocation == null ||
        _lastLoadedLocation!['latitude'] != location['latitude'] ||
        _lastLoadedLocation!['longitude'] != location['longitude'] ||
        _lastLoadedLocation!['city'] != location['city'] ||
        _lastLoadedCalcMethod != method ||
        _lastLoadedAsrMethod != school ||
        _lastLoadedFajrAngle != fajrAngle ||
        _lastLoadedIshaAngle != ishaAngle ||
        _lastLoadedOffsets != offsetsKey) {
      _loadPrayerTimes();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _nextPrayerCountdown.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshBookmarks();
      _refreshExactAlarmState();
      if (_prayerData != null) {
        _calculateNextPrayer();
        _startCountdownTimer();
        _updateWidgetPreferences();
      }
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  String _getCurrentPrayerName() {
    if (_prayerData == null) return '';
    final now = DateTime.now();
    final todayStr = now.toIso8601String().substring(0, 10);

    final prayers = {
      'Fajr': _prayerData!.fajr,
      'Sunrise': _prayerData!.sunrise,
      'Dhuhr': _prayerData!.dhuhr,
      'Asr': _prayerData!.asr,
      'Maghrib': _prayerData!.maghrib,
      'Isha': _prayerData!.isha,
    };

    final List<MapEntry<String, DateTime>> list = [];
    prayers.forEach((name, timeStr) {
      final cleanTime = timeStr.split(' ')[0];
      try {
        list.add(MapEntry(name, DateTime.parse("${todayStr}T$cleanTime:00")));
      } catch (_) {}
    });

    list.sort((a, b) => a.value.compareTo(b.value));

    for (int i = list.length - 1; i >= 0; i--) {
      if (now.isAfter(list[i].value)) {
        return list[i].key;
      }
    }
    return 'Isha';
  }

  Future<void> _loadPrayerTimes() async {
    try {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
      final loc = widget.storage.getLocation();
      final method = widget.storage.getInt('calc_method', defaultValue: 0);
      final school = widget.storage.getInt('asr_method', defaultValue: 0);
      final fajrAngle = widget.storage.getDouble(
        'custom_fajr_angle',
        defaultValue: 18.0,
      );
      final ishaAngle = widget.storage.getDouble(
        'custom_isha_angle',
        defaultValue: 17.0,
      );

      _lastLoadedLocation = loc;
      _lastLoadedCalcMethod = method;
      _lastLoadedAsrMethod = school;
      _lastLoadedFajrAngle = fajrAngle;
      _lastLoadedIshaAngle = ishaAngle;
      _lastLoadedOffsets = _readOffsetsKey();

      final lat = (loc['latitude'] as num?)?.toDouble() ?? 30.0444;
      final lng = (loc['longitude'] as num?)?.toDouble() ?? 31.2357;
      PrayerTimeData data = await ApiService.fetchPrayerTimes(
        latitude: lat,
        longitude: lng,
        method: method,
        school: school,
        customFajr: fajrAngle,
        customIsha: ishaAngle,
      );
      try {
        final now = DateTime.now();
        final tData = await OfflinePrayerService.getPrayerTimes(
          latitude: lat,
          longitude: lng,
          method: method,
          school: school,
          date: DateTime(now.year, now.month, now.day + 1),
          customFajr: fajrAngle,
          customIsha: ishaAngle,
        );
        _tomorrowFajr = tData.fajr;
      } catch (_) {}

      setState(() {
        _prayerData = data;
        _isLoading = false;
      });
      _calculateNextPrayer();
      await _updateWidgetPreferences();
      await NotificationService().schedulePrayerAlarms(data, widget.storage);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              TranslationService.isArabic
                  ? 'فشل تحميل مواقيت الصلاة: $e'
                  : 'Failed to load prayer times: $e',
            ),
          ),
        );
      }
    }
  }

  void _startCountdownTimer() {
    _timer?.cancel();
    if (_prayerData != null) _calculateNextPrayer();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_prayerData != null && mounted) {
        final now = DateTime.now();
        if (_nextPrayerTime != null) {
          final diff = _nextPrayerTime!.difference(now);
          if (diff.isNegative) {
            _calculateNextPrayer();
            _updateWidgetPreferences();
          } else {
            _nextPrayerCountdown.value = diff;
            // Update widget preferences once per minute on minute boundary (second == 0)
            if (now.second == 0) {
              _updateWidgetPreferences();
            }
          }
        } else {
          _calculateNextPrayer();
          _updateWidgetPreferences();
        }
      }
    });
  }

  void _calculateNextPrayer() {
    if (_prayerData == null) return;

    final now = DateTime.now();
    final todayStr = now.toIso8601String().substring(0, 10);

    final prayers = {
      'Fajr': _prayerData!.fajr,
      'Sunrise': _prayerData!.sunrise,
      'Dhuhr': _prayerData!.dhuhr,
      'Asr': _prayerData!.asr,
      'Maghrib': _prayerData!.maghrib,
      'Isha': _prayerData!.isha,
    };

    DateTime? nextPrayerTime;
    String nextPrayerName = '-';

    // Parse times for today
    List<MapEntry<String, DateTime>> todayPrayers = [];
    prayers.forEach((name, timeStr) {
      final cleanTime = timeStr.split(' ')[0];
      final parsed = DateTime.parse("${todayStr}T$cleanTime:00");
      todayPrayers.add(MapEntry(name, parsed));
    });

    todayPrayers.sort((a, b) => a.value.compareTo(b.value));

    for (var entry in todayPrayers) {
      if (entry.value.isAfter(now)) {
        nextPrayerTime = entry.value;
        nextPrayerName = entry.key;
        break;
      }
    }

    if (nextPrayerTime == null) {
      final cleanFajr = (_tomorrowFajr ?? prayers['Fajr']!).split(' ')[0];
      final parts = cleanFajr.split(':');
      final fh = int.tryParse(parts[0]) ?? 5;
      final fm = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
      nextPrayerTime = DateTime(now.year, now.month, now.day + 1, fh, fm);
      nextPrayerName = 'Fajr';
    }

    _nextPrayerCountdown.value = nextPrayerTime.difference(now);
    if (_nextPrayerName != nextPrayerName || _nextPrayerTime != nextPrayerTime) {
      setState(() {
        _nextPrayerName = nextPrayerName;
        _nextPrayerTime = nextPrayerTime;
      });
    }
  }

  String _formatWidgetNextDisplay(Duration duration) {
    if (duration.inHours > 0) {
      final hours = duration.inHours;
      final mins = duration.inMinutes.remainder(60);
      return TranslationService.isArabic
          ? "بعد $hoursس و $minsد"
          : "in ${hours}h ${mins}m";
    } else {
      final mins = duration.inMinutes;
      return TranslationService.isArabic ? "بعد $minsد" : "in ${mins}m";
    }
  }

  Future<void> _updateWidgetPreferences() async {
    if (_prayerData == null) return;
    final prefs = widget.storage;

    // Everything the widget shows, in one key. The countdown on the widget is a
    // native Chronometer fed by the prayer epochs, so a new minute is not a
    // reason to run this pass: it runs when the next prayer, the prayer times,
    // the day, the language or the theme actually change.
    final syncKey = [
      _nextPrayerTime?.millisecondsSinceEpoch ?? 0,
      _nextPrayerName,
      TranslationService.isArabic ? 'ar' : 'en',
      prefs.isDarkMode() ? 'dark' : 'light',
      prefs.getBool('use_24h_format', defaultValue: false) ? '24h' : '12h',
      DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays,
      _prayerData!.fajr,
      _prayerData!.dhuhr,
      _prayerData!.asr,
      _prayerData!.maghrib,
      _prayerData!.isha,
      _prayerData!.hijriDate,
      _getCurrentPrayerName(),
    ].join('|');
    if (syncKey == _lastWidgetSyncKey) return;
    _lastWidgetSyncKey = syncKey;

    Future<void> setStringIfChanged(String key, String val) async {
      if (prefs.getString(key) != val) {
        await prefs.setString(key, val);
      }
    }

    Future<void> setBoolIfChanged(String key, bool val) async {
      if (prefs.getBool(key) != val) {
        await prefs.setBool(key, val);
      }
    }

    final use24h = prefs.getBool('use_24h_format', defaultValue: false);
    await setStringIfChanged(
      'widget_prayer_fajr',
      formatPrayerTime(_prayerData!.fajr, use24h: use24h),
    );
    await setStringIfChanged(
      'widget_prayer_dhuhr',
      formatPrayerTime(_prayerData!.dhuhr, use24h: use24h),
    );
    await setStringIfChanged(
      'widget_prayer_asr',
      formatPrayerTime(_prayerData!.asr, use24h: use24h),
    );
    await setStringIfChanged(
      'widget_prayer_maghrib',
      formatPrayerTime(_prayerData!.maghrib, use24h: use24h),
    );
    await setStringIfChanged(
      'widget_prayer_isha',
      formatPrayerTime(_prayerData!.isha, use24h: use24h),
    );

    final currentActive = _getCurrentPrayerName();
    await setStringIfChanged('widget_active_prayer', currentActive);
    await setBoolIfChanged("widget_is_arabic", TranslationService.isArabic);
    await setBoolIfChanged("widget_is_dark", prefs.isDarkMode());
    await setStringIfChanged(
      "widget_app_name",
      TranslationService.isArabic ? "الندى" : "Al Nada",
    );

    final localizedNextName = TranslationService.t(
      _nextPrayerName.toLowerCase(),
    );
    await setStringIfChanged('widget_next_prayer_name', localizedNextName);

    // Deterministic daily verse & dhikr selection
    final dayOfYear = DateTime.now()
        .difference(DateTime(DateTime.now().year, 1, 1))
        .inDays;

    final dhikrIdx = dayOfYear % _dhikrPresets.length;
    final hadithIdx = dayOfYear % _hadithPresets.length;

    // Every verse the widget can show comes from the mushaf database, the same
    // string the reader draws. A preset that cannot be read is skipped rather
    // than replaced with a second spelling.
    final verseEntries = <Map<String, String>>[];
    for (final preset in _versePresets) {
      final first = preset[1];
      final last = preset.length > 2 ? preset[2] : first;
      final parts = <String>[];
      for (var ayah = first; ayah <= last; ayah++) {
        final text = await ApiService.fetchAyahText(preset[0], ayah);
        if (text.isEmpty) {
          parts.clear();
          break;
        }
        parts.add(text);
      }
      if (parts.isEmpty) continue;
      final range = last > first
          ? '${AyaNum.of(first)}-${AyaNum.of(last)}'
          : AyaNum.of(first);
      verseEntries.add({
        't': parts.join(' '),
        'r': '${Ayah.withoutDiacritics(await ApiService.fetchSurahName(preset[0]))}: $range',
      });
    }
    if (verseEntries.isNotEmpty) {
      final entry = verseEntries[dayOfYear % verseEntries.length];
      await setStringIfChanged('widget_verse_text', entry['t']!);
      await setStringIfChanged('widget_verse_ref', entry['r']!);
    }
    await setStringIfChanged('widget_dhikr_text', _dhikrPresets[dhikrIdx]);
    await setStringIfChanged(
      'widget_hadith_text',
      _hadithPresets[hadithIdx]['text']!,
    );
    await setStringIfChanged(
      'widget_hadith_ref',
      _hadithPresets[hadithIdx]['ref']!,
    );

    // Hourly rotation happens on the widget side: the native providers pick
    // from these lists with the clock, so the content keeps rotating every hour
    // even when the app has not been opened.
    if (verseEntries.isNotEmpty) {
      await setStringIfChanged('widget_verse_list', jsonEncode(verseEntries));
    }
    await setStringIfChanged(
      'widget_hadith_list',
      jsonEncode([
        for (final h in _hadithPresets) {'t': h['text'], 'r': h['ref']},
      ]),
    );
    await setStringIfChanged('widget_dhikr_list', jsonEncode(_dhikrPresets));

    // Hijri date (_prayerData.hijriDate already includes day, month name, and year)
    final hijriDateString = _prayerData!.hijriDate;
    await setStringIfChanged('widget_hijri_date', hijriDateString);

    // Asma ul Husna
    final asmaPresets = [
      {
        'arabic': 'الرَّحْمَنُ',
        'english': 'Ar-Rahman',
        'meaning': 'The Beneficent',
      },
      {
        'arabic': 'الرَّحِيمُ',
        'english': 'Ar-Raheem',
        'meaning': 'The Merciful',
      },
      {
        'arabic': 'الْمَلِكُ',
        'english': 'Al-Malik',
        'meaning': 'The King / Sovereign',
      },
      {
        'arabic': 'الْقُدُّوسُ',
        'english': 'Al-Quddus',
        'meaning': 'The Most Holy',
      },
      {
        'arabic': 'السَّلَامُ',
        'english': 'As-Salam',
        'meaning': 'The Source of Peace',
      },
      {
        'arabic': 'الْمُؤْمِنُ',
        'english': 'Al-Mu\'min',
        'meaning': 'The Infuser of Faith',
      },
      {
        'arabic': 'الْمُهَيْمِنُ',
        'english': 'Al-Muhaymin',
        'meaning': 'The Guardian',
      },
      {'arabic': 'الْعَزِيزُ', 'english': 'Al-Aziz', 'meaning': 'The Mighty'},
      {
        'arabic': 'الْجَبَّارُ',
        'english': 'Al-Jabbar',
        'meaning': 'The Compeller',
      },
      {
        'arabic': 'الْمُتَكَبِّرُ',
        'english': 'Al-Mutakabbir',
        'meaning': 'The Majestic',
      },
      {
        'arabic': 'الْخَالِقُ',
        'english': 'Al-Khaliq',
        'meaning': 'The Creator',
      },
      {
        'arabic': 'الْبَارِئُ',
        'english': 'Al-Bari\'',
        'meaning': 'The Evolver',
      },
      {
        'arabic': 'الْمُصَوِّرُ',
        'english': 'Al-Musawwir',
        'meaning': 'The Fashioner',
      },
      {
        'arabic': 'الْغَفَّارُ',
        'english': 'Al-Ghaffar',
        'meaning': 'The Great Forgiver',
      },
      {
        'arabic': 'الْوَهَّابُ',
        'english': 'Al-Wahhab',
        'meaning': 'The Supreme Bestower',
      },
      {
        'arabic': 'الرَّزَّاقُ',
        'english': 'Ar-Razzaq',
        'meaning': 'The Provider',
      },
      {
        'arabic': 'الْفَتَّاحُ',
        'english': 'Al-Fattah',
        'meaning': 'The Supreme Solver',
      },
      {
        'arabic': 'الْعَلِيمُ',
        'english': 'Al-Alim',
        'meaning': 'The All-Knowing',
      },
      {
        'arabic': 'الْحَكِيمُ',
        'english': 'Al-Hakim',
        'meaning': 'The Perfectly Wise',
      },
      {
        'arabic': 'الْوَدُودُ',
        'english': 'Al-Wadud',
        'meaning': 'The Loving One',
      },
    ];
    final asmaIdx = dayOfYear % asmaPresets.length;
    await setStringIfChanged(
      'widget_asma_arabic',
      asmaPresets[asmaIdx]['arabic']!,
    );
    await setStringIfChanged(
      'widget_asma_english',
      asmaPresets[asmaIdx]['english']!,
    );
    await setStringIfChanged(
      'widget_asma_meaning',
      asmaPresets[asmaIdx]['meaning']!,
    );

    final nextDisplay = _formatWidgetNextDisplay(_nextPrayerCountdown.value);

    if (_nextPrayerTime != null) {
      final nextEpochMs = _nextPrayerTime!.millisecondsSinceEpoch;
      if (prefs.getInt('widget_next_prayer_epoch') != nextEpochMs) {
        await prefs.setInt('widget_next_prayer_epoch', nextEpochMs);
      }
    }

    // Reached only when something the widget shows changed, so one write and
    // one native sync is the right price here.
    await prefs.setString('widget_widget_next_display', nextDisplay);
    await OfflinePrayerService.syncHomeWidgets(
      isArabic: TranslationService.isArabic,
    );
  }

  String _pad(int v) => v.toString().padLeft(2, '0');

  Widget _pill(ThemeData theme, String label, String time, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 14, color: Aya.gold),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        Text(
          formatPrayerTime(
            time,
            use24h: widget.storage.getBool(
              'use_24h_format',
              defaultValue: false,
            ),
          ),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  @override
  /// The six prayers of the guide, as six tiles of their own at the head of
  /// the home grid. Each one opens the existing guide at its own section, so a
  /// prayer is one tap away instead of being buried behind the الصلاة tab.
  ///
  /// They sit above the general grid rather than inside it, under a short gold
  /// heading, so they read as a group at first glance. Nothing is shrunk: same
  /// tile, same three columns.
  Widget _buildPrayerGuides(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: Aya.gold,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              TranslationService.isArabic ? 'الصلوات' : 'The prayers',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Aya.gold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          // Taller cells: at 0.95 the tile was shorter than its own content on
          // narrow screens, so the card drew over the row below it.
          childAspectRatio: 0.85,
          children: [
            _prayerGuideTile(
              theme,
              Icons.self_improvement,
              'الفريضة',
              'The fard',
              'during',
            ),
            _prayerGuideTile(
              theme,
              Icons.volunteer_activism,
              'الجنازة',
              'Funeral',
              'janazah',
            ),
            _prayerGuideTile(
              theme,
              Icons.help_outline,
              'الاستخارة',
              'Istikhara',
              'istikhara',
            ),
            _prayerGuideTile(
              theme,
              Icons.nights_stay,
              'قيام الليل',
              'Qiyam al-layl',
              'qiyam',
            ),
            _prayerGuideTile(
              theme,
              Icons.auto_awesome,
              'النوافل',
              'Nawafil',
              'nawafil',
            ),
            _prayerGuideTile(
              theme,
              Icons.brightness_3,
              'الكسوف',
              'Eclipse',
              'kusuf',
            ),
          ],
        ),
      ],
    );
  }

  Widget _prayerGuideTile(
    ThemeData theme,
    IconData icon,
    String arabic,
    String english,
    String group,
  ) {
    return GridServiceCard(
      theme: theme,
      icon: icon,
      title: TranslationService.isArabic ? arabic : english,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SalahGuideScreen(initialGroup: group),
          ),
        );
      },
    );
  }

  Widget build(BuildContext context) {
    return AyaBackground(
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            Aya.gutter,
            6,
            Aya.gutter,
            18,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _homeHeader(),
              const SizedBox(height: 14),
              _heroCard(),
              // Quiet status line: adhan is scheduled inexactly because the
              // "Alarms & reminders" permission is off.
              ValueListenableBuilder<bool>(
                valueListenable: NotificationService.adhanSchedulingInexact,
                builder: (context, inexact, _) {
                  if (!inexact) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: _notice(
                      TranslationService.isArabic
                          ? 'الأذان مجدول بدون دقة كاملة (إذن «المنبهات والتذكيرات» غير مفعّل)، فقد يتأخر بعض الدقائق.'
                          : 'Adhan is scheduled without exact timing ("Alarms & reminders" permission is off), so it may be a few minutes late.',
                      action: TextButton(
                        onPressed: _openExactAlarmSettings,
                        child: Text(
                          TranslationService.isArabic ? 'فعّلها' : 'Turn on',
                          style: Aya.sans(11, weight: 500, color: Aya.gold),
                        ),
                      ),
                    ),
                  );
                },
              ),
              if (NotificationService.timezoneFallbackToUtc) ...[
                const SizedBox(height: 10),
                _notice(
                  TranslationService.isArabic
                      ? 'تعذر قراءة توقيت الجهاز، لذلك قد تختلف المواقيت قليلاً. فعّل التوقيت التلقائي من إعدادات الهاتف.'
                      : 'The device time zone could not be read, so the times may be a little off. Turn on automatic time in the phone settings.',
                ),
              ],
              if (_hasError) ...[
                const SizedBox(height: 10),
                _notice(
                  TranslationService.isArabic
                      ? 'تعذر تحميل مواقيت الصلاة.'
                      : 'Could not load the prayer times.',
                  action: TextButton(
                    onPressed: _loadPrayerTimes,
                    child: Text(
                      TranslationService.isArabic ? 'إعادة المحاولة' : 'Try again',
                      style: Aya.sans(11, weight: 500, color: Aya.gold),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _continueReadingRow(),
              const SizedBox(height: Aya.groupGap),
              AyaRow(
                icon: Icons.auto_awesome_outlined,
                title: TranslationService.isArabic
                    ? 'الأذكار والأدعية'
                    : 'Azkar and duas',
                subtitle: TranslationService.isArabic
                    ? 'أذكار الصباح والمساء'
                    : 'Morning and evening',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          Scaffold(backgroundColor: Aya.ground, body: AzkarScreen(storage: widget.storage)),
                    ),
                  );
                },
              ),
              const SizedBox(height: Aya.groupGap),
              AyaRow(
                icon: Icons.explore_outlined,
                title: TranslationService.t('qibla'),
                subtitle: _qiblaSubtitle(),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          QiblaScreen(storage: widget.storage),
                    ),
                  );
                },
              ),
              const SizedBox(height: Aya.groupGap),
              AyaRow(
                icon: Icons.self_improvement,
                title: TranslationService.isArabic
                    ? 'تعليم الصلاة'
                    : 'Prayer guide',
                subtitle: TranslationService.isArabic
                    ? 'الفريضة والجنازة والاستخارة'
                    : 'The fard, the funeral, istikhara',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const SalahGuideScreen(initialGroup: 'during'),
                    ),
                  );
                },
              ),
              const SizedBox(height: 2),
              AyaQuietAction(
                label: TranslationService.isArabic ? 'المزيد' : 'More',
                onTap: () => widget.onTabChange(3),
              ),
              const SizedBox(height: Aya.sectionGap),
              _ayahCard(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _homeHeader() {
    return Row(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              TranslationService.isArabic ? 'الندى' : 'Al Nada',
              style: Aya.kufi(22, weight: 700, color: Aya.gold),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.water_drop_outlined,
              size: 17,
              color: Aya.gold,
            ),
          ],
        ),
        const Spacer(),
        AyaSquareButton(
          icon: Icons.notifications_none,
          tooltip: TranslationService.isArabic ? 'التنبيهات' : 'Notifications',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SettingsScreen(
                  storage: widget.storage,
                  onThemeChanged: () {},
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _heroCard() {
    final data = _prayerData;
    final use24h = widget.storage.getBool(
      'use_24h_format',
      defaultValue: false,
    );

    String timeOf(String? raw) {
      if (data == null || raw == null || raw.isEmpty) return '--:--';
      return formatPrayerTime(raw, use24h: use24h);
    }

    const keys = <String>['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
    final slots = <AyaPrayerSlot>[
      AyaPrayerSlot(
        label: TranslationService.t('fajr'),
        time: timeOf(data?.fajr),
        icon: Icons.nightlight_round,
      ),
      AyaPrayerSlot(
        label: TranslationService.t('dhuhr'),
        time: timeOf(data?.dhuhr),
        icon: Icons.wb_sunny_outlined,
      ),
      AyaPrayerSlot(
        label: TranslationService.t('asr'),
        time: timeOf(data?.asr),
        icon: Icons.wb_sunny,
      ),
      AyaPrayerSlot(
        label: TranslationService.t('maghrib'),
        time: timeOf(data?.maghrib),
        icon: Icons.wb_twilight,
      ),
      AyaPrayerSlot(
        label: TranslationService.t('isha'),
        time: timeOf(data?.isha),
        icon: Icons.nights_stay,
      ),
    ];

    var active = keys.indexOf(_nextPrayerName);
    if (active < 0) {
      active = keys.indexOf(_getCurrentPrayerName());
    }

    final nextTime = switch (_nextPrayerName) {
      'Fajr' => data?.fajr,
      'Dhuhr' => data?.dhuhr,
      'Asr' => data?.asr,
      'Maghrib' => data?.maghrib,
      'Isha' => data?.isha,
      _ => null,
    };

    final dateLabel = (data?.gregorianDate.isNotEmpty ?? false)
        ? data!.gregorianDate
        : (data?.hijriDate ?? '');

    return AyaNextPrayerCard(
      prayerName: _nextPrayerName == '-'
          ? (TranslationService.isArabic ? 'المواقيت' : 'Prayer')
          : _prayerLabel(_nextPrayerName),
      prayerTime: timeOf(nextTime),
      dateLabel: dateLabel,
      countdown: _nextPrayerCountdown,
      slots: slots,
      activeIndex: active,
      onTap: () => widget.onTabChange(1),
    );
  }

  String _prayerLabel(String english) {
    switch (english) {
      case 'Fajr':
        return TranslationService.t('fajr');
      case 'Sunrise':
        return TranslationService.t('sunrise');
      case 'Dhuhr':
        return TranslationService.t('dhuhr');
      case 'Asr':
        return TranslationService.t('asr');
      case 'Maghrib':
        return TranslationService.t('maghrib');
      case 'Isha':
        return TranslationService.t('isha');
      default:
        return english;
    }
  }

  String _qiblaSubtitle() {
    final location = widget.storage.getLocation();
    final city = (location['city'] as String?)?.trim() ?? '';
    final lat = (location['latitude'] as num?)?.toDouble();
    final lon = (location['longitude'] as num?)?.toDouble();
    final bearing = (lat == null || lon == null) ? null : _qiblaBearing(lat, lon);
    if (city.isEmpty) {
      return bearing == null
          ? (TranslationService.isArabic ? 'اتجاه الكعبة' : 'Qibla direction')
          : '${AyaNum.of(bearing)}°';
    }
    return bearing == null
        ? city
        : '$city · ${AyaNum.of(bearing)}°';
  }

  /// Great-circle bearing from a position to the Kaaba, in whole degrees.
  static int _qiblaBearing(double latitude, double longitude) {
    const kaabaLat = 21.4225;
    const kaabaLon = 39.8262;
    final phi1 = latitude * math.pi / 180;
    final phi2 = kaabaLat * math.pi / 180;
    final deltaLon = (kaabaLon - longitude) * math.pi / 180;
    final y = math.sin(deltaLon) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLon);
    final degrees = math.atan2(y, x) * 180 / math.pi;
    return ((degrees + 360) % 360).round();
  }

  Widget _continueReadingRow() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _bookmarksFuture,
      builder: (context, snapshot) {
        final bookmarks = snapshot.data ?? const <Map<String, dynamic>>[];
        final last = bookmarks.isEmpty ? null : bookmarks.first;
        final surahName = last?['surahName']?.toString() ?? '';
        final ayahNumber = last?['ayahNumber'];
        final String subtitle;
        if (last == null) {
          subtitle = TranslationService.isArabic
              ? '114 سورة · مكية ومدنية'
              : '114 surahs';
        } else {
          subtitle = TranslationService.isArabic
              ? 'متابعة من سورة $surahName · الآية ${AyaNum.of(ayahNumber)}'
              : 'Continue $surahName · ayah ${AyaNum.of(ayahNumber)}';
        }
        return AyaRow(
          icon: Icons.menu_book_outlined,
          title: TranslationService.t('quran'),
          subtitle: subtitle,
          onTap: () {
            if (last != null) {
              widget.onContinueReading();
              return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => Scaffold(backgroundColor: Aya.ground, body: QuranScreen(storage: widget.storage)),
              ),
            );
          },
        );
      },
    );
  }

  Widget _ayahCard() {
    final verse = _randomVerse;
    final isAr = TranslationService.isArabic;
    final reference =
        '${isAr ? verse.surahNameAr : verse.surahNameEn} · ${AyaNum.of(verse.ayahNumber)}';

    void share() {
      showDialog<void>(
        context: context,
        barrierColor: Colors.black54,
        builder: (_) => ShareCardDialog(
          title: isAr ? 'آية اليوم' : 'Verse of the day',
          categoryOrSource: reference,
          mainText: verse.arabic,
          translationText: verse.translation,
          footnote: reference,
        ),
      );
    }

    return GestureDetector(
      // A long press is invisible on its own, so the card also carries a share
      // button in its eyebrow row. Both open the same sheet, with the same four
      // styles, as every other share in the app.
      onLongPress: share,
      child: AyaCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AyaEyebrow(
                  isAr ? 'آية اليوم' : 'Verse of the day',
                ),
              ),
              IconButton(
                icon: const Icon(Icons.share_rounded, size: 17),
                color: Aya.gold,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                tooltip: isAr ? 'مشاركة كصورة' : 'Share as image',
                onPressed: share,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            verse.arabic,
            textAlign: TextAlign.center,
            style: Aya.ayahMushaf,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              reference,
              style: Aya.caption,
            ),
          ),
        ],
      ),
      ),
    );
  }

  /// Sends the user to the system screen where "Alarms & reminders" is
  /// granted. Below Android 12 the native side reports the permission as
  /// granted and skips the settings intent, so this is never reachable there.
  Future<void> _openExactAlarmSettings() async {
    try {
      const platform = MethodChannel('com.quran.aya/system');
      await platform.invokeMethod('requestExactAlarmPermission');
    } catch (_) {}
  }

  /// Re-reads the permission when the app comes back, so the notice goes away
  /// the moment the user actually turned it on instead of on the next rebuild.
  /// The native ExactAlarmPermissionReceiver re-arms the stored alarms on the
  /// grant, and MainScaffold rebuilds the schedule on resume.
  Future<void> _refreshExactAlarmState() async {
    if (!NotificationService.adhanSchedulingInexact.value) return;
    try {
      const platform = MethodChannel('com.quran.aya/system');
      final granted =
          await platform.invokeMethod<bool>('checkExactAlarmPermission') ??
              true;
      if (granted && mounted) {
        NotificationService.adhanSchedulingInexact.value = false;
      }
    } catch (_) {}
  }

  Widget _notice(String text, {Widget? action}) {
    return AyaCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            size: 16,
            color: Aya.goldMid,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Aya.sans(11, weight: 400, color: Aya.textSecondary),
            ),
          ),
          if (action != null) action,
        ],
      ),
    );
  }
}
