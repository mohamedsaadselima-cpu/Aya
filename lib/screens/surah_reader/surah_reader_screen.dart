import '../../utils/ayah_mark_display.dart';
import '../../widgets/aya_switch.dart';
import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/quran_models.dart';
import '../../services/api_service.dart';
import '../../services/local_quran_service.dart';
import '../../models/offline_surahs.dart';
import '../../services/reciters_cache_service.dart';
import '../../services/storage_service.dart';
import '../../services/audio_manager.dart';
import '../../services/tajweed_service.dart';
import '../../utils/mushaf_lines.dart';
import '../../utils/mushaf_page_content.dart';
import '../../utils/reading_position.dart';
import '../../utils/text_helpers.dart';
import '../../utils/arabic_reference.dart';
import '../../utils/quran_share_text.dart';
import '../../widgets/share_ayah_dialog.dart';
import '../../widgets/mushaf_page_body.dart';
import '../tajweed_guide_screen.dart';
import '../../theme/aya_design.dart';

part 'surah_reader_audio.dart';
part 'surah_reader_bookmarks.dart';
part 'surah_reader_ui.dart';
part 'surah_reader_autoscroll.dart';
part 'surah_reader_navigation.dart';
part 'surah_reader_data.dart';
part 'surah_reader_actions.dart';

class SurahReaderScreen extends StatefulWidget {
  final Surah surah;
  final StorageService storage;
  final int? initialAyahNumber;
  final bool isInsidePager;
  final bool hideAppBar;
  final String? readingMode;
  final String? translationEdition;
  final String? quranScriptType;
  final double? fontSizeMultiplier;
  final Function(double scale)? onFontSizeMultiplierChanged;
  final VoidCallback? onGoToNext;
  final VoidCallback? onGoToPrev;
  /// External hifz notifier from the pager — when provided, the reader
  /// mirrors this notifier instead of its own internal one.
  final ValueNotifier<bool>? hifzNotifier;
  /// External tajweed notifier from the pager — when provided, the reader
  /// mirrors this notifier instead of its own internal one.
  final ValueNotifier<bool>? tajweedNotifier;

  const SurahReaderScreen({
    super.key,
    required this.surah,
    required this.storage,
    this.initialAyahNumber,
    this.isInsidePager = false,
    this.hideAppBar = false,
    this.readingMode,
    this.translationEdition,
    this.quranScriptType,
    this.fontSizeMultiplier,
    this.onFontSizeMultiplierChanged,
    this.onGoToNext,
    this.onGoToPrev,
    this.hifzNotifier,
    this.tajweedNotifier,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen>
    with SingleTickerProviderStateMixin {
  late Surah _currentSurah;

  /// Prefetch bookkeeping for the next page's lines. The token is bumped every
  /// time a page builds, so a prefetch queued for a page the reader has already
  /// scrolled past is dropped instead of built.
  int _prefetchToken = 0;
  bool _prefetchPending = false;

  List<Surah> _allSurahs = [];
  bool _swipeSurahNavigation = true;

  List<Ayah> _ayahList = [];
  bool _isLoading = true;
  double _fontSizeMultiplier = 1.0;
  double _baseFontSizeMultiplier = 1.0;
  String _readingMode =
      'translation';

  /// The juz and page of the ayah currently in view, so the header always names
  /// where the reader actually is and not where the surah happens to start.
  final ValueNotifier<int> _visibleJuzNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> _visibleHizbNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> _visiblePageNotifier = ValueNotifier<int>(0);

  /// Layout facts the header needs: the ayahs of each chunk, the chunk's plain
  /// text and where each ayah starts in it, and where each ayah's first line
  /// sits inside the chunk. Measured once per chunk, with the style the reader
  /// paints with, so the header can name the ayah under the reading line.
  final Map<int, List<Ayah>> _chunkAyahs = <int, List<Ayah>>{};
  final Map<int, ChunkLayout> _chunkLayouts = <int, ChunkLayout>{};
  final Map<int, List<double>> _chunkAyahTops = <int, List<double>>{};

  /// The built lines of each chunk, kept until the column width or the face
  /// changes: a page costs a TextPainter layout per candidate line.
  final Map<String, MushafChunkLines> _mushafLineCache =
      <String, MushafChunkLines>{};
  TextStyle? _chunkTextStyle;
  TextStyle? _markTextStyle;
  bool _headerFrameScheduled = false; // 'translation', 'arabic_only', 'tafseer', 'continuous'
  String _translationEdition = 'en.sahih';
  String _quranScriptType = 'hafs';

  /// The basmalah line above the first ayah; filled from the database on load.
  String _basmalahText = Ayah.basmalahText;
  bool _isBookmarked = false;
  int? _bookmarkedAyahNumber;
  int? _lastScrolledAyah;
  // ValueNotifiers so toggling hifz/masking never remounts the ListView.
  final ValueNotifier<bool> _hifzNotifier = ValueNotifier(false);
  final ValueNotifier<Set<int>> _unmaskedNotifier = ValueNotifier({});
  // Convenience getters so existing code compiles unchanged.
  bool get _isHifzMode => _hifzNotifier.value;
  Set<int> get _unmaskedAyahs => _unmaskedNotifier.value;
  final ValueNotifier<bool> _tajweedNotifier = ValueNotifier(true);
  bool get _isTajweedEnabled => _tajweedNotifier.value;

  Ticker? _ticker;
  double _scrollSpeed = 1.0;
  int _speedLevel = 2;
  bool _isAutoScrolling = false;
  Timer? _resumeTimer;
  bool _isAutoScrollPaused = false;
  bool _hideContinuousBorders = false;
  bool _tafsirLoaded = false;
  Timer? _savePositionTimer;

  bool _isLoadingReciters = false;
  List<dynamic> _dynamicReciters = [];
  final Set<int> _selectedAyahs = {};

  // ── Cached computed values ──────────────────────────────────
  /// Cached selected Quran font — read once from storage, never per-ayah.
  String _selectedFont = 'font-qpc-hafs';
  /// Cached Hizb/Juz range string for AppBar — recomputed only on ayah load.
  String _hizbRangeText = '';

  final AutoScrollController _scrollController = AutoScrollController();
  final Map<int, GlobalKey> _ayahKeys = {};
  final Map<int, GlobalKey> _pageKeys = {};
  final Map<int, List<GestureRecognizer>> _pageRecognizers = {};
  double? _horizontalDragStartX;
  int _scrollToAyahSequence = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onReaderScroll);
    // The system bars stay visible in both settings. immersiveSticky reports a
    // zero top inset while the bars are hidden, so the header was laid out at
    // y=0 and the revealed status bar drew over it; keeping the bars up means
    // the inset is always real and no header can sit under the status bar.
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    _currentSurah = widget.surah;
    // Use pager-provided overrides if available, otherwise read from storage
    _readingMode = widget.readingMode ??
        widget.storage.getString('reading_mode', defaultValue: 'continuous');
    // Legacy: if readingMode was persisted as 'hifz', ignore it (hifz is now
    // a separate notifier, not a reading mode).
    if (_readingMode == 'hifz') {
      _readingMode = 'continuous';
    }
    // Wire external hifz notifier from pager (if provided).
    if (widget.hifzNotifier != null) {
      // Sync initial value
      _hifzNotifier.value = widget.hifzNotifier!.value;
      // Mirror any future changes
      widget.hifzNotifier!.addListener(_onExternalHifzChanged);
    }
    _quranScriptType = widget.quranScriptType ??
        widget.storage.getString('quran_script_type', defaultValue: 'hafs');
    // offeredScripts, not supportedScripts: a reading can still have its text
    // bundled (supported) while the app no longer offers it. Checking the wider
    // set let a stored Warsh or Qalun preference through this guard and drew a
    // reading the app does not offer, so the guard now matches what is offered.
    if (_quranScriptType != 'hafs' &&
        !LocalQuranService.offeredScripts.contains(_quranScriptType)) {
      _quranScriptType = 'hafs';
      widget.storage.setString('quran_script_type', 'hafs');
    }
    _hideContinuousBorders = widget.storage.getBool(
      'setting_hide_continuous_borders',
      defaultValue: false,
    );
    _swipeSurahNavigation = widget.storage.getBool(
      'swipe_surah_navigation',
      defaultValue: true,
    );
    _fontSizeMultiplier = widget.fontSizeMultiplier ??
        widget.storage.getDouble('setting_quran_font_size_multiplier', defaultValue: 1.0);
    // A size saved before the floor existed is lifted to it on open.
    if (_fontSizeMultiplier < Aya.mushafMinMultiplier) {
      _fontSizeMultiplier = Aya.mushafMinMultiplier;
    }
    if (widget.tajweedNotifier != null) {
      _tajweedNotifier.value = widget.tajweedNotifier!.value;
      widget.tajweedNotifier!.addListener(_onExternalTajweedChanged);
    } else {
      _tajweedNotifier.value = widget.storage.getBool(
        'tajweed_enabled',
        defaultValue: true,
      );
    }
    // Cache font once — avoids repeated SharedPrefs reads per-ayah (fix #4).
    _selectedFont = widget.storage.getString(
      'quran_font',
      defaultValue: 'font-qpc-hafs',
    );
    // A face cut for another reading's orthography is no longer offered.
    // Migrate a saved choice so the font picker always has a matching entry.
    final savedFace = widget.storage.getString('quran_arabic_font');
    if (savedFace.isNotEmpty &&
        !Aya.ayahFonts.any((face) => face.family == savedFace)) {
      widget.storage.setString('quran_arabic_font', Aya.mushafFamily);
    }
    _translationEdition = widget.translationEdition ??
        widget.storage.getString(
          'default_translation',
          defaultValue: 'en.sahih',
        );
    _loadAyahs();
    _fetchDynamicReciters(_quranScriptType);
    _checkBookmarkStatus();
    _loadAllSurahs();
    AudioManager.instance.playState.addListener(_onPlayStateChanged);
  }

  @override
  void didUpdateWidget(SurahReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fontSizeMultiplier != null &&
        widget.fontSizeMultiplier != oldWidget.fontSizeMultiplier) {
      setState(() {
        _fontSizeMultiplier = widget.fontSizeMultiplier!;
      });
    }
    if (widget.translationEdition != null &&
        widget.translationEdition != oldWidget.translationEdition) {
      _translationEdition = widget.translationEdition!;
      _loadAyahs();
    }
  }

  @override
  /// Recomputes the header once per frame while the reader scrolls. Reading
  /// the position is cheap but not free, and a scroll can fire several times
  /// in a frame, so the work is coalesced.
  void _onReaderScroll() {
    if (_headerFrameScheduled) return;
    _headerFrameScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _headerFrameScheduled = false;
      if (!mounted) return;
      updateHeaderFromReadingPosition();
    });
  }

  /// Names the ayah at the reading line, then puts its juz and page in the
  /// header. Ayah level, not chunk level: a chunk is five ayahs and can
  /// straddle a paper page, and a threshold on the chunk lags the ayah in view.
  @visibleForTesting
  void updateHeaderFromReadingPosition({double readingFraction = 0.35}) {
    if (_chunkLayouts.isEmpty) return;
    final RenderBox? screen = context.findRenderObject() as RenderBox?;
    if (screen == null || !screen.hasSize) return;
    final double readingY = screen.size.height * readingFraction;

    for (final int index in _chunkLayouts.keys) {
      final RenderBox? box =
          _pageKeys[index]?.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final double top = box.localToGlobal(Offset.zero).dy;
      final double height = box.size.height;
      if (readingY < top || readingY >= top + height) continue;

      final ChunkLayout layout = _chunkLayouts[index]!;
      final List<Ayah> ayahs = _chunkAyahs[index] ?? const <Ayah>[];
      if (ayahs.isEmpty) return;

      // The chunk paints its own lines, so it also records where each ayah's
      // first line sits. Nothing is measured a second time here, and the header
      // can never disagree with the page about where a line breaks.
      final List<double>? tops = _chunkAyahTops[index];
      if (tops == null) return;

      final int? at = ayahIndexAtY(tops: tops, localY: readingY - top);
      if (at == null || at >= ayahs.length) return;
      final Ayah ayah = ayahs[at];
      if (ayah.juz > 0) _visibleJuzNotifier.value = ayah.juz;
      if (ayah.hizb > 0) _visibleHizbNotifier.value = ayah.hizb;
      if (ayah.page > 0) _visiblePageNotifier.value = ayah.page;
      return;
    }
  }

  void dispose() {
    _visibleJuzNotifier.dispose();
    _visibleHizbNotifier.dispose();
    _visiblePageNotifier.dispose();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    AudioManager.instance.playState.removeListener(_onPlayStateChanged);
    widget.hifzNotifier?.removeListener(_onExternalHifzChanged);
    widget.tajweedNotifier?.removeListener(_onExternalTajweedChanged);
    _savePositionTimer?.cancel();
    _ticker?.dispose();
    _resumeTimer?.cancel();
    _scrollController.removeListener(_onReaderScroll);
    _scrollController.dispose();
    for (var recs in _pageRecognizers.values) {
      for (var r in recs) {
        r.dispose();
      }
    }
    _pageRecognizers.clear();
    _hifzNotifier.dispose();
    _unmaskedNotifier.dispose();
    _tajweedNotifier.dispose();
    super.dispose();
  }

  void _updateReaderState(VoidCallback fn) {
    if (mounted) {
      setState(fn);
    }
  }

  TextStyle _getArabicTextStyle(
    double fontSize, {
    double? height,
    Color? color,
    FontWeight? fontWeight,
    Color? backgroundColor,
  }) {
    final customFont = widget.storage.getString('quran_arabic_font', defaultValue: '');
    // Only a face listed in Aya.ayahFonts may draw ayah text. The Hafs-only work
    // already sent a saved Warsh or Qalun to the mushaf face; this sends every
    // other removed face there too, so a stale Amiri or Scheherazade value can
    // never draw ayat.
    final fontFamily = Aya.ayahFonts.any((face) => face.family == customFont)
        ? customFont
        : Aya.ayahFonts
            .firstWhere(
              (face) => face.key == _selectedFont,
              orElse: () => Aya.ayahFonts.first,
            )
            .family;

    final isQpc = fontFamily == Aya.mushafFamily;
    final qpcSize = fontSize * Aya.mushafScale;
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: Aya.mushafFallback,
      // Never under the floor: at smaller sizes the QPC marks run together.
      fontSize: isQpc
          ? (qpcSize < Aya.mushafMinSize ? Aya.mushafMinSize : qpcSize)
          : fontSize,
      height: isQpc ? Aya.mushafLineHeight : height,
      color: color,
      fontWeight: fontWeight,
      backgroundColor: backgroundColor,
    );
  }

  /// Returns the cached Hizb/Juz range string (fix #5).
  /// Call [_computeHizbRangeText] after loading ayahs to refresh.
  String _getHizbRangeText() => _hizbRangeText;

  void _computeHizbRangeText() {
    // Hafs carries a per-ayah hizb from the database and Warsh now carries
    // one from the bundled hizb/quarter table, so both can show it. The other
    // Qira'at still have juz in their data but no hizb, and a hizb taken from
    // the surah would be wrong for almost every ayah, so they keep showing the
    // juz alone until they get a table of their own.
    final bool hizbKnown =
        _quranScriptType == 'hafs' || _ayahList.any((e) => e.hizb > 0);
    if (_ayahList.isEmpty) {
      final String juzText =
          "${'الجزء'} ${_currentSurah.startingJuz}";
      _hizbRangeText = hizbKnown
          ? "$juzText • ${'الحزب'} ${_currentSurah.startingHizb}"
          : juzText;
      return;
    }
    final uniqueJuz = _ayahList.map((e) => e.juz).toSet().toList()..sort();
    final uniqueHizb = (hizbKnown
            ? _ayahList.map((e) => e.hizb)
            : _ayahList.map((e) => e.hizb).where((h) => h > 0))
        .toSet()
        .toList()
      ..sort();

    final String juzText = uniqueJuz.length == 1
        ? "${'الجزء'} ${uniqueJuz.first}"
        : "${'الجزء'} ${uniqueJuz.first}-${uniqueJuz.last}";

    if (uniqueHizb.isEmpty) {
      _hizbRangeText = juzText;
      return;
    }

    final String hizbText = uniqueHizb.length == 1
        ? "${'الحزب'} ${uniqueHizb.first}"
        : "${'الحزب'} ${uniqueHizb.first}-${uniqueHizb.last}";

    _hizbRangeText = "$juzText • $hizbText";
  }

  void _toggleHifzMode() {
    // Toggle via ValueNotifier ONLY — zero setState, zero rebuilds, zero SnackBar toast.
    final next = !_hifzNotifier.value;
    _hifzNotifier.value = next;
    _unmaskedNotifier.value = {};
  }

  /// Mirrors changes from the pager's external hifzNotifier.
  void _onExternalHifzChanged() {
    if (widget.hifzNotifier == null) return;
    _hifzNotifier.value = widget.hifzNotifier!.value;
    _unmaskedNotifier.value = {}; // reset revealed set on each toggle
  }

  /// Mirrors changes from the pager's external tajweedNotifier.
  void _onExternalTajweedChanged() {
    if (widget.tajweedNotifier == null) return;
    _tajweedNotifier.value = widget.tajweedNotifier!.value;
  }

  void _toggleAyahMasking(int ayahNum) {
    if (!_isHifzMode) return;
    // Mutate via ValueNotifier — no setState, preserves scroll position.
    final current = Set<int>.from(_unmaskedNotifier.value);
    if (current.contains(ayahNum)) {
      current.remove(ayahNum);
    } else {
      current.add(ayahNum);
    }
    _unmaskedNotifier.value = current;
  }

  void _toggleTajweedMode() {
    final next = !_tajweedNotifier.value;
    _tajweedNotifier.value = next;
    widget.storage.setBool('tajweed_enabled', next);
  }

  void updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  void _navigateToSurahWithAnimation(int nextSurahNum, bool goingForward) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            SurahReaderScreen(
              surah: _allSurahs.isNotEmpty
                  ? _allSurahs[nextSurahNum - 1]
                  : Surah(
                      number: nextSurahNum,
                      name: allOfflineSurahs[nextSurahNum - 1].name,
                      englishName:
                          allOfflineSurahs[nextSurahNum - 1].englishName,
                      englishNameTranslation: '',
                      numberOfAyahs:
                          allOfflineSurahs[nextSurahNum - 1].numberOfAyahs,
                      revelationType: '',
                    ),
              storage: widget.storage,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final begin = Offset(goingForward ? 0.3 : -0.3, 0.0);
          return SlideTransition(
            position: Tween(begin: begin, end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeOutCubic))
              .animate(animation),
            child: FadeTransition(
              opacity: Tween(begin: 0.0, end: 1.0)
                .chain(CurveTween(curve: Curves.easeOutCubic))
                .animate(animation),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = widget.storage.isDarkMode();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: widget.hideAppBar ? null : AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentSurah.englishName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              "${_currentSurah.name} • ${_getHizbRangeText()}",
              style: TextStyle(
                fontSize: 11,
                color: theme.appBarTheme.foregroundColor?.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        actions: [
          // Hifz icon — uses ValueListenableBuilder so ONLY the icon
          // repaints when toggled; the rest of the screen stays frozen.
          ValueListenableBuilder<bool>(
            valueListenable: _hifzNotifier,
            builder: (context, isHifz, _) => IconButton(
              icon: Icon(
                isHifz ? Icons.school : Icons.school_outlined,
                color: isHifz
                    ? Aya.gold
                    : (Theme.of(context).textTheme.bodyLarge?.color ?? Aya.textPrimary).withValues(alpha: 0.7),
              ),
              onPressed: _toggleHifzMode,
              tooltip: "وضع التسميع والحفظ",
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.auto_stories,
              color: Aya.gold,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TajweedGuideScreen(storage: widget.storage),
                ),
              );
            },
            tooltip: 'دليل أحكام التجويد والتشكيل',
          ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.chrome_reader_mode,
              color:
                  (Theme.of(context).textTheme.bodyLarge?.color ??
                  Aya.textPrimary),
            ),
            tooltip: "تغيير نمط العرض",
            // cardColor is a 3.5% overlay meant to sit ON a surface; a menu
            // painted with it lets the page behind read through the labels.
            color: Aya.popupFill,
            onSelected: (mode) async {
              setState(() {
                _readingMode = mode;
                widget.storage.setString('reading_mode', mode);
              });
              if (mode == 'tafseer') {
                await _ensureTafsirLoaded();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'continuous',
                child: Row(
                  children: [
                    Icon(
                      Icons.menu_book,
                      color: _readingMode == 'continuous'
                          ? Aya.gold
                          : Theme.of(context).disabledColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "المصحف المتصل",
                      style: TextStyle(
                        color: _readingMode == 'continuous'
                            ? Aya.gold
                            : null,
                        fontWeight: _readingMode == 'continuous'
                            ? FontWeight.bold
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'arabic_only',
                child: Row(
                  children: [
                    Icon(
                      Icons.text_format,
                      color: _readingMode == 'arabic_only'
                          ? Aya.gold
                          : Theme.of(context).disabledColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "العربية فقط",
                      style: TextStyle(
                        color: _readingMode == 'arabic_only'
                            ? Aya.gold
                            : null,
                        fontWeight: _readingMode == 'arabic_only'
                            ? FontWeight.bold
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'translation',
                child: Row(
                  children: [
                    Icon(
                      Icons.translate,
                      color: _readingMode == 'translation'
                          ? Aya.gold
                          : Theme.of(context).disabledColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "الترجمة",
                      style: TextStyle(
                        color: _readingMode == 'translation'
                            ? Aya.gold
                            : null,
                        fontWeight: _readingMode == 'translation'
                            ? FontWeight.bold
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'tafseer',
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: _readingMode == 'tafseer'
                          ? Aya.gold
                          : Theme.of(context).disabledColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "التفسير",
                      style: TextStyle(
                        color: _readingMode == 'tafseer'
                            ? Aya.gold
                            : null,
                        fontWeight: _readingMode == 'tafseer'
                            ? FontWeight.bold
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.text_fields),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (context) => StatefulBuilder(
                  builder: (context, setModalState) {
                    return DraggableScrollableSheet(
                      initialChildSize: 0.85,
                      minChildSize: 0.5,
                      maxChildSize: 0.95,
                      expand: false,
                      builder: (context, scrollController) => SingleChildScrollView(
                        controller: scrollController,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                          Text(
                            'إعدادات القراءة',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // ── Tajweed toggle — matches gold app theme ──
                          ValueListenableBuilder<bool>(
                            valueListenable: _tajweedNotifier,
                            builder: (context, isTajweed, _) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: isTajweed
                                      ? Aya.gold.withValues(alpha: 0.12)
                                      : theme.dividerColor.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isTajweed
                                        ? Aya.gold.withValues(alpha: 0.4)
                                        : theme.dividerColor,
                                    width: 1,
                                  ),
                                ),
                                child: AyaSwitchTile(
                                  leading: Icon(
                                    Icons.palette_outlined,
                                    color: isTajweed
                                        ? Aya.gold
                                        : theme.disabledColor,
                                  ),
                                  title: Text(
                                    'تلوين أحكام التجويد',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'تلوين أحرف التجويد (غنة، قلقلة، مد...)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Aya.textSecondary,
                                    ),
                                  ),
                                  value: isTajweed,
                                  onChanged: (val) {
                                    _toggleTajweedMode();
                                  },
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                          // ── Font Switcher (3.1) — hidden while one face is allowed ──
                          if (Aya.ayahFonts.length > 1)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'خط المصحف',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: Aya.textSecondary,
                                  ),
                                ),
                                SizedBox(
                                  width: 170,
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: widget.storage.getString('quran_arabic_font', defaultValue: Aya.mushafFamily),
                                    dropdownColor: Aya.popupFill, borderRadius: BorderRadius.circular(Aya.radiusRow),
                                    underline: SizedBox(),
                                    icon: Icon(Icons.arrow_drop_down, color: Aya.gold),
                                    items: [
                                      for (final face in Aya.ayahFonts)
                                        DropdownMenuItem(
                                          value: face.family,
                                          child: Text('${face.labelAr} (${face.family})'),
                                        ),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) {
                                        widget.storage.setString('quran_arabic_font', val);
                                        setModalState(() {});
                                        setState(() {});
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 16),
                          if (LocalQuranService.offeredScripts.length > 1)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'الرواية',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Aya.textSecondary,
                                ),
                              ),

                              SizedBox(
                                width: 170,
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  value: _quranScriptType,
                                  dropdownColor: Aya.popupFill, borderRadius: BorderRadius.circular(Aya.radiusRow),
                                  underline: SizedBox(),
                                  icon: Icon(
                                    Icons.arrow_drop_down,
                                    color: Aya.gold,
                                  ),
                                  items: LocalQuranService.offeredScripts
                                      .map(
                                        (v) => DropdownMenuItem(
                                          value: v,
                                          child: Text(
                                            LocalQuranService.scriptLabels[v]![
                                                0],
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (String? newValue) {
                                    if (newValue != null) {
                                      setModalState(() {
                                        _quranScriptType = newValue;
                                      });
                                      setState(() {
                                        _quranScriptType = newValue;
                                      });
                                      widget.storage.setString(
                                        'quran_script_type',
                                        newValue,
                                      );

                                      // Switch reciter
                                      if (newValue == 'hafs') {
                                        widget.storage.setString(
                                          'default_reciter',
                                          'ar.alafasy',
                                        );
                                      }

                                      _fetchDynamicReciters(
                                        newValue,
                                        modalSetState: setModalState,
                                      );
                                      _loadAyahs();
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'القارئ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Aya.textSecondary,
                                ),
                              ),
                              if (_isLoadingReciters)
                                SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Aya.gold,
                                  ),
                                )
                              else if (_quranScriptType == 'hafs')
                                SizedBox(
                                  width: 170,
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: (() {
                                      final cur = widget.storage.getString(
                                        'default_reciter',
                                        defaultValue: 'ar.alafasy',
                                      );
                                      return availableReciters.any((r) => r.id == cur)
                                          ? cur
                                          : 'ar.alafasy';
                                    })(),
                                    dropdownColor: Aya.popupFill, borderRadius: BorderRadius.circular(Aya.radiusRow),
                                    underline: const SizedBox(),
                                    icon: Icon(
                                      Icons.arrow_drop_down,
                                      color: Aya.gold,
                                    ),
                                    items:
                                        (List.from(availableReciters)..sort(
                                              (a, b) =>
                                                  a.nameAr.compareTo(b.nameAr),
                                            ))
                                            .map<DropdownMenuItem<String>>((r) {
                                              return DropdownMenuItem(
                                                value: r.id,
                                                child: Text(
                                                  r.nameAr,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              );
                                            })
                                            .toList(),
                                    selectedItemBuilder:
                                        (BuildContext context) {
                                          return (List.from(
                                                availableReciters,
                                              )..sort(
                                                (a, b) =>
                                                    a.nameAr.compareTo(
                                                        b.nameAr,
                                                      ),
                                              ))
                                              .map((r) {
                                                return Transform.translate(
                                                  offset: Offset(
                                                    8,
                                                    0,
                                                  ),
                                                  child: Align(
                                                    alignment:
                                                        AlignmentDirectional
                                                            .centerStart,
                                                    child: Text(
                                                      r.nameAr,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                );
                                              })
                                              .toList();
                                        },
                                    onChanged: (String? val) {
                                      if (val != null) {
                                        AudioManager.instance.stop();
                                        widget.storage.setString(
                                          'default_reciter',
                                          val,
                                        );

                                        setModalState(() {});
                                        setState(() {});

                                        // Audio stopped on reciter change
                                      }
                                    },
                                  ),
                                )
                              else
                                SizedBox(
                                  width: 170,
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: (() {
                                      final current =
                                          widget.storage.getString(
                                            'default_reciter',
                                          );
                                      if (!current.startsWith(
                                            'mp3quran_server_',
                                          ) ||
                                          _dynamicReciters.isEmpty)
                                        return null;
                                      final serverCurrent = current.substring(
                                        16,
                                      );
                                      final match = _dynamicReciters.where((r) {
                                        final moshaf = r['moshaf'] as List;
                                        if (moshaf.isEmpty) return false;
                                        return (moshaf[0]['server']
                                                as String) ==
                                            serverCurrent;
                                      }).toList();
                                      return match.isNotEmpty
                                          ? serverCurrent
                                          : null;
                                    })(),
                                    dropdownColor: Aya.popupFill, borderRadius: BorderRadius.circular(Aya.radiusRow),
                                    underline: const SizedBox(),
                                    icon: Icon(
                                      Icons.arrow_drop_down,
                                      color: Aya.gold,
                                    ),
                                    items: _dynamicReciters
                                        .map((r) {
                                          final moshaf = r['moshaf'] as List;
                                          if (moshaf.isEmpty) return null;
                                          final server =
                                              moshaf[0]['server'] as String;
                                          return DropdownMenuItem(
                                            value: server,
                                            child: Text(
                                              r['name'] as String,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          );
                                        })
                                        .whereType<DropdownMenuItem<String>>()
                                        .toList(),
                                    selectedItemBuilder:
                                        (BuildContext context) {
                                          return _dynamicReciters.map((r) {
                                            final moshaf = r['moshaf'] as List;
                                            if (moshaf.isEmpty)
                                              return const SizedBox.shrink();
                                            return Transform.translate(
                                              offset: Offset(
                                                8,
                                                0,
                                              ),
                                              child: Align(
                                                alignment: AlignmentDirectional
                                                    .centerStart,
                                                child: Text(
                                                  r['name'] as String,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            );
                                          }).toList();
                                        },
                                    onChanged: (String? val) async {
                                      if (val != null) {
                                        AudioManager.instance.stop();
                                        widget.storage.setString(
                                          'default_reciter',
                                          'mp3quran_server_$val',
                                        );

                                        setModalState(() {});
                                        setState(() {});

                                        // Audio stopped on reciter change
                                      }
                                    },
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "ترجمة المعاني",
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Aya.textSecondary,
                                ),
                              ),
                              Container(
                                width: 170,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: theme.dividerColor,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  value: availableTranslations.any(
                                    (t) => t.identifier == _translationEdition,
                                  )
                                      ? _translationEdition
                                      : 'en.sahih',
                                  dropdownColor: Aya.popupFill, borderRadius: BorderRadius.circular(Aya.radiusRow),
                                  underline: const SizedBox(),
                                  icon: Icon(
                                    Icons.arrow_drop_down,
                                    color: Aya.gold,
                                  ),
                                  items: availableTranslations.map((t) {
                                    return DropdownMenuItem(
                                      value: t.identifier,
                                      child: Text(
                                        t.nameAr,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (v) async {
                                    if (v != null) {
                                      _translationEdition = v;
                                      await widget.storage.setString(
                                        'default_translation',
                                        v,
                                      );
                                      setModalState(() {});
                                      setState(() {});
                                      await _loadAyahs();
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'حجم الخط العربي',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Aya.textSecondary,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      Icons.remove_circle_outline,
                                      color: Aya.gold,
                                    ),
                                    onPressed: () {
                                      _changeFontSize(-0.1);
                                      setModalState(() {});
                                    },
                                  ),
                                  Text(
                                    "${toArabicDigits((_fontSizeMultiplier * 100).toInt())}٪",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.add_circle_outline,
                                      color: Aya.gold,
                                    ),
                                    onPressed: () {
                                      _changeFontSize(0.1);
                                      setModalState(() {});
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: widget.isInsidePager
            ? null
            : (details) {
                _horizontalDragStartX = details.globalPosition.dx;
              },
        onHorizontalDragEnd: widget.isInsidePager
            ? null
            : (details) {
                if (!_swipeSurahNavigation) return;
                if (_horizontalDragStartX != null) {
                  final screenWidth = MediaQuery.of(context).size.width;
                  if (_horizontalDragStartX! < 40 ||
                      _horizontalDragStartX! > screenWidth - 40) {
                    _horizontalDragStartX = null;
                    return;
                  }
                }
                if (details.primaryVelocity == null) return;
                if (details.primaryVelocity! > 150) {
                  _goToNextSurah();
                } else if (details.primaryVelocity! < -150) {
                  _goToPrevSurah();
                }
                _horizontalDragStartX = null;
              },
        onScaleStart: (details) {
          _baseFontSizeMultiplier = _fontSizeMultiplier;
        },
        onScaleUpdate: (details) {
          if (details.scale == 1.0) return;
          setState(() {
            double scaleDiff = details.scale - 1.0;
            double adjustedScale = 1.0 + (scaleDiff * 2.5);
            _fontSizeMultiplier = (_baseFontSizeMultiplier * adjustedScale)
                .clamp(Aya.mushafMinMultiplier, 3.0);
          });
          widget.onFontSizeMultiplierChanged?.call(_fontSizeMultiplier);
        },
        onScaleEnd: (details) {
          widget.storage.setDouble(
            'setting_quran_font_size_multiplier',
            _fontSizeMultiplier,
          );
          widget.onFontSizeMultiplierChanged?.call(_fontSizeMultiplier);
        },
        // The body is deliberately not wrapped in an AnimatedSwitcher.
        // It used to be, and that is what made opening or changing a surah
        // flash: the whole page (loading spinner included) cross-faded from
        // opacity 0 while sliding in from 30% of its width, so for 350 ms the
        // page underneath showed through the gaps and the ayah text moved.
        // The pager already moves whole pages between surahs, so this page
        // stays opaque and appears at once.
          child: _isLoading
              ? Center(
                  key: ValueKey('loading'),
                  child: CircularProgressIndicator(color: Aya.gold),
                )
              : Column(
                  key: ValueKey(_currentSurah.number),
                  children: [
                    Expanded(
                      child: ValueListenableBuilder<AudioPlayState>(
                        valueListenable: AudioManager.instance.playState,
                        builder: (context, playState, child) {
                          return Stack(
                            children: [
                              Column(
                                children: [
                                  // Multi-selection action bar
                                  if (_selectedAyahs.isNotEmpty)
                                    Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Aya.gold,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Aya.ground.withValues(alpha: 0.15),
                                            blurRadius: 6,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        children: [
                                          IconButton(
                                            icon: Icon(Icons.close, color: Aya.ground),
                                            onPressed: _clearAyahSelection,
                                            tooltip: "إلغاء التحديد",
                                          ),
                                          Text(
                                            "${toArabicDigits(_selectedAyahs.length)} آيات محددة",
                                            style: TextStyle(
                                              color: Aya.ground,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            icon: Icon(Icons.copy, color: Aya.ground),
                                            onPressed: _copySelectedAyahsText,
                                            tooltip: "نسخ",
                                          ),
                                          IconButton(
                                            icon: Icon(Icons.share, color: Aya.ground),
                                            onPressed: _shareSelectedAyahsText,
                                            tooltip: "مشاركة",
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (playState.title.isNotEmpty)
                                    _buildTopMiniPlayer(
                                      theme,
                                      isDark,
                                      playState,
                                    ),
                                  if (_readingMode != 'continuous' &&
                                      playState.title.isEmpty)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      color: theme.cardColor,
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.volume_up,
                                            color: Aya.gold,
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'الاستماع للسورة كاملة',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const Spacer(),
                                          ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Aya.primary,
                                              foregroundColor: Aya.ground,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 4,
                                                  ),
                                              textStyle: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            icon:
                                                (playState.isLoading &&
                                                    playState.surahNum ==
                                                        _currentSurah.number &&
                                                    playState.ayahNum == 0)
                                                ? SizedBox(
                                                    width: 12,
                                                    height: 12,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Aya.ground,
                                                        ),
                                                  )
                                                : (playState.isPlaying &&
                                                      playState.surahNum ==
                                                          _currentSurah.number)
                                                ? const Icon(
                                                    Icons.pause,
                                                    size: 16,
                                                  )
                                                : const Icon(
                                                    Icons.play_arrow,
                                                    size: 16,
                                                  ),
                                            label: Text(
                                              (playState.isLoading &&
                                                      playState.surahNum ==
                                                          _currentSurah
                                                              .number &&
                                                      playState.ayahNum == 0)
                                                  ? ('تحميل...')
                                                  : (playState.isPlaying &&
                                                        playState.surahNum ==
                                                            _currentSurah
                                                                .number)
                                                  ? ('إيقاف')
                                                  : 'تشغيل',
                                            ),
                                            onPressed: () {
                                              if (playState.isPlaying &&
                                                  playState.surahNum ==
                                                      _currentSurah.number) {
                                                AudioManager.instance
                                                    .togglePlayPause();
                                              } else {
                                                _playAudioWithDisclaimer();
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'جاري تشغيل سورة ${_currentSurah.name}...',
                                                    ),
                                                    duration: const Duration(
                                                      seconds: 2,
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  Expanded(
                                    child: _readingMode == 'continuous'
                                        ? _buildContinuousLayout(playState)
                                        : ValueListenableBuilder<bool>(
                                            valueListenable: _hifzNotifier,
                                            builder: (context, isHifz, _) => ValueListenableBuilder<Set<int>>(
                                              valueListenable: _unmaskedNotifier,
                                              builder: (context, unmasked, _) => ValueListenableBuilder<bool>(
                                                valueListenable: _tajweedNotifier,
                                                builder: (context, isTajweed, _) => NotificationListener<ScrollNotification>(
                                                  onNotification: (notification) {
                                                    if (notification is ScrollEndNotification) {
                                                      if (_ayahList.isNotEmpty && _scrollController.hasClients) {
                                                        final offset = _scrollController.offset;
                                                        final approxIndex = (offset / 160.0).floor().clamp(0, _ayahList.length - 1);
                                                        _debouncedSavePosition(_currentSurah.number, _ayahList[approxIndex].numberInSurah);
                                                      }
                                                    }
                                                    return false;
                                                  },
                                                  child: ListView.builder(
                                                    controller: _scrollController,
                                                    physics: const BouncingScrollPhysics(),
                                                    padding: EdgeInsets.only(
                                                      top: 8,
                                                      bottom: 16.0 + MediaQuery.of(context).padding.bottom + 58.0 + 16.0,
                                                    ),
                                                    itemCount: _ayahList.length + 1,
                                                    itemBuilder: (context, index) {
                                                      if (index == 0) {
                                                        if (_currentSurah.number == 9) {
                                                          return const SizedBox.shrink();
                                                        }
                                                        bool hasBismillahEmbedded = false;
                                                        if (_ayahList.isNotEmpty) {
                                                          hasBismillahEmbedded = Ayah.startsWithBasmalah(_ayahList.first.text);
                                                        }
                                                        if (hasBismillahEmbedded) {
                                                          return const SizedBox.shrink();
                                                        }
                                                        return Container(
                                                          alignment: Alignment.center,
                                                          padding: EdgeInsets.symmetric(vertical: 24),
                                                          child: Text(
                                                            _basmalahText,
                                                            style: _getArabicTextStyle(
                                                              22 * _fontSizeMultiplier,
                                                              color: Aya.gold,
                                                            ),
                                                          ),
                                                        );
                                                      }
                                                      final ayah = _ayahList[index - 1];
                                                      final showHizbHeader = index == 1 ||
                                                          (index > 1 && ayah.hizb != 0 && ayah.hizb != _ayahList[index - 2].hizb) ||
                                                          (index > 1 && ayah.hizb == 0 && ayah.juz != _ayahList[index - 2].juz);
                                                      return Column(
                                                        children: [
                                                          if (showHizbHeader)
                                                            _buildHizbDivider(ayah.hizb, ayah.juz),
                                                          _buildAyahCard(
                                                            ayah,
                                                            theme,
                                                            playState,
                                                          ),
                                                        ],
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                              if (_readingMode == 'continuous')
                                _buildAutoScrollFloatingControls(
                                  isDark,
                                  playState,
                                ),
                              if (playState.isPlaying &&
                                  playState.surahNum != 0 &&
                                  playState.surahNum != _currentSurah.number)
                                Positioned(
                                  top: 16,
                                  left: 16,
                                  right: 16,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Aya.goldMid.withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black26,
                                          blurRadius: 4,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.music_note,
                                          color: Aya.textPrimary,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'يتم الآن تشغيل سورة أخرى',
                                          style: TextStyle(
                                            color: Aya.textPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
      ),
    );
  }
}
