import '../../widgets/aya_switch.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/quran_models.dart';
import '../../services/storage_service.dart';
import '../../services/local_quran_service.dart';
import '../../services/reciters_cache_service.dart';
import '../../services/audio_manager.dart';
import '../../models/offline_surahs.dart';
import '../tajweed_guide_screen.dart';
import 'surah_reader_screen.dart';
import '../../utils/text_helpers.dart';
import '../../theme/aya_design.dart';

class SurahPagerScreen extends StatefulWidget {
  final Surah initialSurah;
  final StorageService storage;
  final int? initialAyahNumber;

  const SurahPagerScreen({
    super.key,
    required this.initialSurah,
    required this.storage,
    this.initialAyahNumber,
  });

  @override
  _SurahPagerScreenState createState() => _SurahPagerScreenState();
}

class _SurahPagerScreenState extends State<SurahPagerScreen> {
  late PageController _pageController;
  int _currentPage = 0;
  int _reloadKey = 0;
  String _readingMode = 'continuous';
  String _quranScriptType = 'hafs';
  String _translationEdition = 'en.sahih';
  double _fontSizeMultiplier = 1.0;
  bool _isPinching = false;
  double _basePinchMultiplier = 1.0;
  bool _showZoomPill = false;
  Timer? _zoomPillTimer;
  List<dynamic> _dynamicReciters = [];
  // Hifz is a separate notifier — never part of _readingMode, so
  // toggling it never remounts or rebuilds the SurahReaderScreen.
  final ValueNotifier<bool> _hifzNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _tajweedNotifier = ValueNotifier(true);

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialSurah.number - 1;
    _pageController = PageController(initialPage: _currentPage);
    _readingMode = widget.storage.getString(
      'reading_mode',
      defaultValue: 'continuous',
    );
    if (_readingMode == 'madinah_page') {
      _readingMode = 'continuous';
      widget.storage.setString('reading_mode', 'continuous');
    }
    _quranScriptType = widget.storage.getString(
      'quran_script_type',
      defaultValue: 'hafs',
    );
    if (!LocalQuranService.offeredScripts.contains(_quranScriptType)) {
      _quranScriptType = 'hafs';
      widget.storage.setString('quran_script_type', 'hafs');
    }
    _translationEdition = widget.storage.getString(
      'default_translation',
      defaultValue: 'en.sahih',
    );
    _fontSizeMultiplier = widget.storage.getDouble(
      'setting_quran_font_size_multiplier',
      defaultValue: 1.0,
    );
    _tajweedNotifier.value = widget.storage.getBool(
      'tajweed_enabled',
      defaultValue: true,
    );
  }

  @override
  void dispose() {
    _zoomPillTimer?.cancel();
    _pageController.dispose();
    _hifzNotifier.dispose();
    _tajweedNotifier.dispose();
    super.dispose();
  }

  int _riwayahIdFor(String script) {
    switch (script) {
      case 'warsh':
        return 2;
      case 'qaloon':
        return 5;
      case 'shuba':
        return 15;
      case 'duri':
        return 13;
      case 'susi':
        return 7;
      case 'bazzi':
        return 4;
      case 'qunbul':
        return 6;
      default:
        return 1;
    }
  }

  /// Save reciter for current Qira'ah AND sync to global default_reciter
  /// (used by AudioManager for playback).
  void _saveReciter(String val) {
    AudioManager.instance.stop();
    widget.storage.setString('default_reciter_$_quranScriptType', val);
    widget.storage.setString('default_reciter', val);
    if (mounted) setState(() {});
  }

  /// Read reciter for a Qira'ah. Falls back to global default_reciter for
  /// Hafs, otherwise returns empty string (auto-select first available).
  String _getReciterFor(String script) {
    final perKey = widget.storage.getString('default_reciter_$script');
    if (perKey.isNotEmpty) return perKey;
    // For Hafs, try legacy global key
    if (script == 'hafs') {
      final old = widget.storage.getString('default_reciter');
      if (old.isNotEmpty && !old.startsWith('mp3quran_server_')) {
        return old;
      }
    }
    return script == 'hafs' ? 'ar.alafasy' : '';
  }

  void _onQiraahChanged(String val) {
    widget.storage.setString('quran_script_type', val);
    setState(() {
      _quranScriptType = val;
      _reloadKey++;
    });
  }

  void _changeFontSize(double delta) {
    setState(() {
      _fontSizeMultiplier = (_fontSizeMultiplier + delta).clamp(
        Aya.mushafMinMultiplier,
        1.8,
      );
    });
    widget.storage.setDouble(
      'setting_quran_font_size_multiplier',
      _fontSizeMultiplier,
    );
  }

  @override
  Widget build(BuildContext context) {
    final freshTranslation = widget.storage.getString(
      'default_translation',
      defaultValue: 'en.sahih',
    );
    if (freshTranslation != _translationEdition) {
      _translationEdition = freshTranslation;
      _reloadKey++;
    }
    final theme = Theme.of(context);
    final surahData = allOfflineSurahs[_currentPage];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        // The Arabic name, once: the page below carries it again in the
        // mushaf's own header, and a Latin transliteration over it read as a
        // half-translated app.
        title: Text(
          surahData.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        actions: [
          // Hifz icon — ValueListenableBuilder so ONLY the icon repaints,
          // the PageView and readers are never remounted.
          ValueListenableBuilder<bool>(
            valueListenable: _hifzNotifier,
            builder: (context, isHifz, _) => IconButton(
              icon: Icon(
                isHifz ? Icons.school : Icons.school_outlined,
                color: isHifz
                    ? Aya.gold
                    : (theme.appBarTheme.iconTheme?.color ?? Aya.textPrimary)
                          .withValues(alpha: 0.8),
              ),
              onPressed: () {
                _hifzNotifier.value = !_hifzNotifier.value;
              },
              tooltip: "وضع التسميع والحفظ",
            ),
          ),
          IconButton(
            icon: Icon(Icons.auto_stories, color: Aya.gold),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      TajweedGuideScreen(storage: widget.storage),
                ),
              );
            },
            tooltip: 'دليل أحكام التجويد والتشكيل',
          ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.chrome_reader_mode,
              color: theme.appBarTheme.iconTheme?.color ?? Aya.textPrimary,
            ),
            tooltip: "تغيير نمط العرض",
            color: theme.cardColor,
            onSelected: (mode) {
              setState(() => _readingMode = mode);
              widget.storage.setString('reading_mode', mode);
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
                        color: _readingMode == 'continuous' ? Aya.gold : null,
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
                        color: _readingMode == 'arabic_only' ? Aya.gold : null,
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
                        color: _readingMode == 'translation' ? Aya.gold : null,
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
                        color: _readingMode == 'tafseer' ? Aya.gold : null,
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
            onPressed: () => _showReadingSettings(context, theme),
          ),
        ],
      ),
      body: GestureDetector(
        onScaleStart: (details) {
          if (details.pointerCount >= 2) {
            _isPinching = true;
            _basePinchMultiplier = _fontSizeMultiplier;
            setState(() {});
          }
        },
        onScaleUpdate: (details) {
          if (_isPinching && details.scale != 1.0) {
            final double scaleDiff = details.scale - 1.0;
            final double newScale =
                (_basePinchMultiplier * (1.0 + scaleDiff * 1.5)).clamp(
                  0.7,
                  2.2,
                );
            setState(() {
              _fontSizeMultiplier = newScale;
              _showZoomPill = true;
            });
          }
        },
        onScaleEnd: (details) {
          if (_isPinching) {
            _isPinching = false;
            widget.storage.setDouble(
              'setting_quran_font_size_multiplier',
              _fontSizeMultiplier,
            );
            setState(() {});
            _zoomPillTimer?.cancel();
            _zoomPillTimer = Timer(const Duration(milliseconds: 1000), () {
              if (mounted) setState(() => _showZoomPill = false);
            });
          }
        },
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              // Build the neighbouring surah pages while the reader is idle
              // instead of during the drag that reveals them. A page costs
              // about 108 ms to build and lay out, and paying that inside the
              // gesture is what made the swipe between surahs heavy.
              allowImplicitScrolling: true,
              physics: _isPinching
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              itemCount: 114,
              onPageChanged: (page) => setState(() => _currentPage = page),
              itemBuilder: (context, index) {
                final surahNum = index + 1;
                final data = allOfflineSurahs[index];
                final surah = Surah(
                  number: surahNum,
                  name: data.name,
                  englishName: data.englishName,
                  englishNameTranslation: '',
                  numberOfAyahs: data.numberOfAyahs,
                  revelationType: '',
                );

                return SurahReaderScreen(
                  key: ValueKey(
                    'surah_${_reloadKey}_${_translationEdition}_${_readingMode}_${_quranScriptType}_$surahNum',
                  ),
                  surah: surah,
                  storage: widget.storage,
                  translationEdition: _translationEdition,
                  initialAyahNumber: surahNum == widget.initialSurah.number
                      ? widget.initialAyahNumber
                      : null,
                  isInsidePager: true,
                  hideAppBar: true,
                  readingMode: _readingMode,
                  hifzNotifier: _hifzNotifier,
                  tajweedNotifier: _tajweedNotifier,
                  quranScriptType: _quranScriptType,
                  fontSizeMultiplier: _fontSizeMultiplier,
                  onFontSizeMultiplierChanged: (newScale) {
                    setState(() => _fontSizeMultiplier = newScale);
                  },
                  onGoToNext: () {
                    if (index < 113) {
                      _pageController.animateToPage(
                        index + 1,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                  onGoToPrev: () {
                    if (index > 0) {
                      _pageController.animateToPage(
                        index - 1,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                );
              },
            ),
            if (_showZoomPill)
              Positioned(
                top: 14,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Aya.ground.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Aya.gold, width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Aya.ground.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      "${toArabicDigits((_fontSizeMultiplier * 100).toInt())}٪",
                      style: TextStyle(
                        color: Aya.gold,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showReadingSettings(BuildContext context, ThemeData theme) {
    // Read fresh from storage every time the popup opens
    String storedReciter = _getReciterFor(_quranScriptType);
    String storedTranslation = widget.storage.getString(
      'default_translation',
      defaultValue: 'en.sahih',
    );
    String storedTafsir = widget.storage.getString(
      'default_tafsir',
      defaultValue: 'ar.muyassar',
    );
    String storedFont = widget.storage.getString(
      'quran_font',
      defaultValue: 'font-qpc-hafs',
    );
    bool loadingReciters = false;
    List<dynamic> dynamicReciters = List.from(_dynamicReciters);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                24 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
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
                    // ── Tajweed toggle — top of sheet, matches gold app theme ──
                    ValueListenableBuilder<bool>(
                      valueListenable: _tajweedNotifier,
                      builder: (ctx, isTajweed, _) {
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
                            ),
                          ),
                          child: AyaSwitchTile(
                            leading: Icon(
                              Icons.palette_outlined,
                              color: isTajweed ? Aya.gold : theme.disabledColor,
                            ),
                            title: Text(
                              'تلوين أحكام التجويد',
                              style: const TextStyle(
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
                              widget.storage.setBool('tajweed_enabled', val);
                              _tajweedNotifier.value = val;
                            },
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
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
                              dropdownColor: Aya.popupFill,
                              borderRadius: BorderRadius.circular(
                                Aya.radiusRow,
                              ),
                              underline: const SizedBox(),
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: Aya.gold,
                              ),
                              items: LocalQuranService.offeredScripts.map((v) {
                                final label =
                                    LocalQuranService.scriptLabels[v]![0];
                                return DropdownMenuItem(
                                  value: v,
                                  child: Text(
                                    label,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (v) async {
                                if (v == null) return;
                                setModalState(() => loadingReciters = true);
                                _onQiraahChanged(v);
                                if (v != 'hafs') {
                                  dynamicReciters =
                                      await RecitersCacheService.getRecitersForRiwayah(
                                        _riwayahIdFor(v),
                                      );
                                  _dynamicReciters = dynamicReciters;
                                  // Select previously chosen reciter for this Qira'ah
                                  final prev = _getReciterFor(v);
                                  if (prev.isNotEmpty &&
                                      dynamicReciters.any((r) {
                                        final m = r['moshaf'] as List;
                                        return m.isNotEmpty &&
                                            ('mp3quran_server_${m[0]['server']}' ==
                                                prev);
                                      })) {
                                    storedReciter = prev;
                                  } else if (dynamicReciters.isNotEmpty) {
                                    final m =
                                        dynamicReciters[0]['moshaf'] as List;
                                    if (m.isNotEmpty) {
                                      storedReciter =
                                          'mp3quran_server_${m[0]['server']}';
                                      _saveReciter(storedReciter);
                                    }
                                  }
                                } else {
                                  storedReciter = _getReciterFor('hafs');
                                  _saveReciter(storedReciter);
                                }
                                setModalState(() => loadingReciters = false);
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
                        loadingReciters
                            ? SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Aya.gold,
                                ),
                              )
                            : _quranScriptType == 'hafs'
                            ? SizedBox(
                                width: 170,
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  value:
                                      availableReciters.any(
                                        (r) => r.id == storedReciter,
                                      )
                                      ? storedReciter
                                      : 'ar.alafasy',
                                  dropdownColor: Aya.popupFill,
                                  borderRadius: BorderRadius.circular(
                                    Aya.radiusRow,
                                  ),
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
                                          .map<DropdownMenuItem<String>>(
                                            (r) => DropdownMenuItem(
                                              value: r.id,
                                              child: Text(
                                                r.nameAr,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      storedReciter = v;
                                      _saveReciter(v);
                                      setModalState(() {});
                                    }
                                  },
                                ),
                              )
                            : SizedBox(
                                width: 170,
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  value: (() {
                                    if (!storedReciter.startsWith(
                                          'mp3quran_server_',
                                        ) ||
                                        dynamicReciters.isEmpty)
                                      return null;
                                    final sc = storedReciter.substring(16);
                                    return dynamicReciters.any(
                                          (r) =>
                                              (r['moshaf'] as List)
                                                  .isNotEmpty &&
                                              (r['moshaf'][0]['server']
                                                      as String) ==
                                                  sc,
                                        )
                                        ? sc
                                        : null;
                                  })(),
                                  dropdownColor: Aya.popupFill,
                                  borderRadius: BorderRadius.circular(
                                    Aya.radiusRow,
                                  ),
                                  underline: const SizedBox(),
                                  icon: Icon(
                                    Icons.arrow_drop_down,
                                    color: Aya.gold,
                                  ),
                                  items:
                                      (dynamicReciters
                                              .where(
                                                (r) => (r['moshaf'] as List)
                                                    .isNotEmpty,
                                              )
                                              .toList()
                                            ..sort(
                                              (a, b) => (a['name'] as String)
                                                  .compareTo(
                                                    b['name'] as String,
                                                  ),
                                            ))
                                          .map(
                                            (r) => DropdownMenuItem<String>(
                                              value:
                                                  (r['moshaf'][0]['server']
                                                      as String),
                                              child: Text(
                                                r['name'] as String,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      storedReciter = 'mp3quran_server_$v';
                                      _saveReciter('mp3quran_server_$v');
                                      setModalState(() {});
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
                          'ترجمة القرآن',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Aya.textSecondary,
                          ),
                        ),
                        SizedBox(
                          width: 170,
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value:
                                availableTranslations.any(
                                  (t) => t.identifier == storedTranslation,
                                )
                                ? storedTranslation
                                : 'en.sahih',
                            dropdownColor: Aya.popupFill,
                            borderRadius: BorderRadius.circular(Aya.radiusRow),
                            underline: const SizedBox(),
                            icon: Icon(Icons.arrow_drop_down, color: Aya.gold),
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
                                storedTranslation = v;
                                _translationEdition = v;
                                _reloadKey++;
                                await widget.storage.setString(
                                  'default_translation',
                                  v,
                                );
                                setModalState(() {});
                                if (mounted) setState(() {});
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
                          'التفسير الافتراضي',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Aya.textSecondary,
                          ),
                        ),
                        SizedBox(
                          width: 170,
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value:
                                availableTafsirs.any(
                                  (t) => t.identifier == storedTafsir,
                                )
                                ? storedTafsir
                                : 'ar.muyassar',
                            dropdownColor: Aya.popupFill,
                            borderRadius: BorderRadius.circular(Aya.radiusRow),
                            underline: const SizedBox(),
                            icon: Icon(Icons.arrow_drop_down, color: Aya.gold),
                            items: availableTafsirs.map((t) {
                              return DropdownMenuItem(
                                value: t.identifier,
                                child: Text(
                                  t.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (v) async {
                              if (v != null) {
                                storedTafsir = v;
                                _reloadKey++;
                                await widget.storage.setString(
                                  'default_tafsir',
                                  v,
                                );
                                setModalState(() {});
                                if (mounted) setState(() {});
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (Aya.ayahFonts.length > 1)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'خط نص القرآن',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Aya.textSecondary,
                            ),
                          ),
                          SizedBox(
                            width: 170,
                            child: DropdownButton<String>(
                              isExpanded: true,
                              value:
                                  Aya.ayahFonts.any((f) => f.key == storedFont)
                                  ? storedFont
                                  : Aya.ayahFonts.first.key,
                              dropdownColor: Aya.popupFill,
                              borderRadius: BorderRadius.circular(
                                Aya.radiusRow,
                              ),
                              underline: const SizedBox(),
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: Aya.gold,
                              ),
                              items: [
                                for (final face in Aya.ayahFonts)
                                  DropdownMenuItem(
                                    value: face.key,
                                    child: Text(face.labelAr),
                                  ),
                              ],
                              onChanged: (v) async {
                                if (v != null) {
                                  storedFont = v;
                                  _reloadKey++;
                                  await widget.storage.setString(
                                    'quran_font',
                                    v,
                                  );
                                  setModalState(() {});
                                  if (mounted) setState(() {});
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
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
