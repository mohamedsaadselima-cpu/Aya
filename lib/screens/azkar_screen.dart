import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../services/azkar_data.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../utils/arabic_reference.dart';
import '../utils/quran_share_text.dart';
import '../widgets/share_card_dialog.dart';
import 'salah_guide_screen.dart';
import '../theme/aya_design.dart';

class AzkarScreen extends StatefulWidget {
  final StorageService storage;
  final int initialTabIndex;

  const AzkarScreen({
    super.key,
    required this.storage,
    this.initialTabIndex = 0,
  });

  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, int> _countsCache = {};
  bool _showTranslation = true;
  bool _showTransliteration = true;
  List<AzkarItem> _myAzkar = [];

  /// The soft yellow-green a dhikr or a name of Allah takes once it is done.
  /// Deliberately not the app's deep green, so it reads on a dark background.
  static const Color _doneGreen = Color(0xFFA9C46A);

  /// A deeper olive for the check and border on the light themes, where the
  /// soft green above would nearly disappear.
  static const Color _doneGreenInk = Color(0xFF5C7222);

  Color _doneInk(ThemeData theme) =>
      theme.brightness == Brightness.dark ? _doneGreen : _doneGreenInk;

  /// Numbers of the names of Allah the reader has marked as read.
  final Set<int> _readNames = <int>{};

  @override
  void initState() {
    super.initState();
    _showTranslation = widget.storage.getBool(
      'azkar_show_translation',
      defaultValue: !TranslationService.isArabic,
    );
    _showTransliteration = widget.storage.getBool(
      'azkar_show_transliteration',
      defaultValue: !TranslationService.isArabic,
    );
    _tabController = TabController(
      length: 16,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _tabController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    _loadMyAzkar();
    // A v2 map is one read, so the real numbers are on screen from the first
    // frame. Only the one-time migration from the old keys is deferred, so a
    // counter never paints zero and then jumps.
    if (widget.storage.getString(_countsKey).isNotEmpty) {
      _initializeCounts();
      _loadReadNames();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _initializeCounts();
        _loadReadNames();
        setState(() {});
      });
    }
  }

  @override
  void didUpdateWidget(covariant AzkarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTabIndex != widget.initialTabIndex ||
        _tabController.index != widget.initialTabIndex) {
      _tabController.animateTo(widget.initialTabIndex);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  static const String _countsKey = 'azkar_counts_v2';
  static const String _readNamesKey = 'asma_read_v2';

  /// One JSON map instead of 150 single-key reads on the way in. The old
  /// per-item keys are left in place so a bad migration is recoverable.
  void _initializeCounts() {
    final raw = widget.storage.getString(_countsKey);
    if (raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        map.forEach((key, value) {
          if (value is int) _countsCache[key] = value;
        });
        return;
      } catch (_) {
        // Fall through to the one-time migration below.
      }
    }
    for (final list in AzkarData.allCategories) {
      for (var item in list) {
        _countsCache[item.id] = widget.storage.getInt(
          'azkar_count_${item.id}',
          defaultValue: item.startCount,
        );
      }
    }
    _saveCounts();
  }

  void _saveCounts() {
    widget.storage.setString(_countsKey, jsonEncode(_countsCache));
  }

  void _loadMyAzkar() {
    final raw = widget.storage.getString('my_azkar_json', defaultValue: '[]');
    try {
      final List<dynamic> decoded = jsonDecode(raw);
      _myAzkar = decoded.map((e) => AzkarItem(
        id: e['id'] as String,
        arabic: e['arabic'] as String,
        transliteration: e['transliteration'] as String? ?? '',
        translation: e['translation'] as String? ?? '',
        count: e['count'] as int? ?? 1,
        reference: e['reference'] as String? ?? '',
      )).toList();
    } catch (_) {
      _myAzkar = [];
    }
  }

  void _loadReadNames() {
    final raw = widget.storage.getString(_readNamesKey);
    if (raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        _readNames.addAll(list.whereType<int>());
        return;
      } catch (_) {
        // Fall through to the one-time migration below.
      }
    }
    for (final name in NamesOfAllahData.names) {
      if (widget.storage.getBool('asma_read_${name.number}')) {
        _readNames.add(name.number);
      }
    }
    _saveReadNames();
  }

  void _saveReadNames() {
    widget.storage.setString(_readNamesKey, jsonEncode(_readNames.toList()));
  }

  /// Same affordance as the azkar tabs: one tap puts the counter back to zero.
  void _resetReadNames() {
    setState(() {
      _readNames.clear();
    });
    _saveReadNames();
    HapticFeedback.mediumImpact();
  }

  void _toggleNameRead(int number) {
    setState(() {
      if (!_readNames.remove(number)) {
        _readNames.add(number);
      }
    });
    _saveReadNames();
    HapticFeedback.selectionClick();
  }

  void _saveMyAzkar() {
    final data = _myAzkar.map((e) => {
      'id': e.id,
      'arabic': e.arabic,
      'transliteration': e.transliteration,
      'translation': e.translation,
      'count': e.count,
      'reference': e.reference,
    }).toList();
    widget.storage.setString('my_azkar_json', jsonEncode(data));
  }

  void _addMyAzkar() {
    final arabicCtrl = TextEditingController();
    final translitCtrl = TextEditingController();
    final translationCtrl = TextEditingController();
    final countCtrl = TextEditingController(text: '1');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(TranslationService.isArabic ? "أضف ذكر" : "Add Dhikr"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: arabicCtrl,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  labelText: TranslationService.isArabic ? "النص العربي" : "Arabic Text",
                  border: const OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: translitCtrl,
                decoration: InputDecoration(
                  labelText: TranslationService.isArabic ? "النطق (اختياري)" : "Transliteration (optional)",
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: translationCtrl,
                decoration: InputDecoration(
                  labelText: TranslationService.isArabic ? "الترجمة (اختياري)" : "Translation (optional)",
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: countCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: TranslationService.isArabic ? "عدد المرات" : "Count",
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(TranslationService.isArabic ? "إلغاء" : "Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (arabicCtrl.text.trim().isEmpty) return;
              final id = 'my_${DateTime.now().millisecondsSinceEpoch}';
              setState(() {
                _myAzkar.add(AzkarItem(
                  id: id,
                  arabic: arabicCtrl.text.trim(),
                  transliteration: translitCtrl.text.trim(),
                  translation: translationCtrl.text.trim(),
                  count: int.tryParse(countCtrl.text) ?? 1,
                  reference: '',
                ));
              });
              _saveMyAzkar();
              Navigator.pop(ctx);
            },
            child: Text(TranslationService.isArabic ? "إضافة" : "Add"),
          ),
        ],
      ),
    );
  }

  void _deleteMyAzkar(int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(TranslationService.isArabic ? "حذف الذكر" : "Delete Dhikr"),
        content: Text(TranslationService.isArabic
            ? "هل أنت متأكد من حذف هذا الذكر؟"
            : "Are you sure you want to delete this dhikr?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(TranslationService.isArabic ? "إلغاء" : "Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Aya.danger),
            onPressed: () {
              setState(() {
                _myAzkar.removeAt(index);
              });
              _saveMyAzkar();
              Navigator.pop(ctx);
            },
            child: Text(TranslationService.isArabic ? "حذف" : "Delete"),
          ),
        ],
      ),
    );
  }

  void _editMyAzkar(int index) {
    if (index < 0 || index >= _myAzkar.length) return;
    final item = _myAzkar[index];

    final arabicCtrl = TextEditingController(text: item.arabic);
    final translitCtrl = TextEditingController(text: item.transliteration);
    final translationCtrl = TextEditingController(text: item.translation);
    final countCtrl = TextEditingController(text: item.count.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(TranslationService.isArabic ? "تعديل الذكر" : "Edit Dhikr"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: arabicCtrl,
                maxLines: 3,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  labelText: TranslationService.isArabic ? "نص الذكر" : "Arabic Text",
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: translitCtrl,
                decoration: InputDecoration(
                  labelText: TranslationService.isArabic
                      ? "النطق اللاتيني (اختياري)"
                      : "Transliteration (Optional)",
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: translationCtrl,
                decoration: InputDecoration(
                  labelText: TranslationService.isArabic
                      ? "الترجمة (اختياري)"
                      : "Translation (Optional)",
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: countCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: TranslationService.isArabic ? "عدد المرات" : "Count",
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(TranslationService.isArabic ? "إلغاء" : "Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (arabicCtrl.text.trim().isEmpty) return;
              setState(() {
                _myAzkar[index] = AzkarItem(
                  id: item.id,
                  arabic: arabicCtrl.text.trim(),
                  transliteration: translitCtrl.text.trim(),
                  translation: translationCtrl.text.trim(),
                  count: int.tryParse(countCtrl.text) ?? item.count,
                  reference: localizeReference(item.reference),
                );
              });
              _saveMyAzkar();
              Navigator.pop(ctx);
            },
            child: Text(TranslationService.isArabic ? "حفظ" : "Save"),
          ),
        ],
      ),
    );
  }

  void _showMyAzkarOptionsSheet(int index, AzkarItem item) {
    final isAr = TranslationService.isArabic;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Aya.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: Aya.gold),
                title: Text(isAr ? "تعديل الذكر" : "Edit Dhikr"),
                onTap: () {
                  Navigator.pop(ctx);
                  _editMyAzkar(index);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Aya.danger),
                title: Text(isAr ? "حذف الذكر" : "Delete Dhikr"),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteMyAzkar(index);
                },
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined, color: Aya.gold),
                title: Text(isAr ? "مشاركة كصورة" : "Share as Image"),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder: (_) => ShareCardDialog(
                      title: isAr ? 'ذكر مخصص' : 'Custom Dhikr',
                      categoryOrSource: isAr ? 'أذكاري' : 'My Azkar',
                      mainText: item.arabic,
                      translationText: item.translation.isNotEmpty ? item.translation : null,
                      footnote: '${item.count}x',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Aya.gold),
                title: Text(isAr ? "مشاركة كنص" : "Share Text"),
                onTap: () {
                  Navigator.pop(ctx);
                  SharePlus.instance.share(
                    ShareParams(
                      text: '${normaliseQuranicMarksForSharing(item.arabic)}\n\n— ${isAr ? "أذكاري" : "My Azkar"} • Al Nada App',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined, color: Aya.gold),
                title: Text(isAr ? "نسخ" : "Copy Text"),
                onTap: () {
                  Navigator.pop(ctx);
                  copyAyahToClipboard(item.arabic);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr ? 'تم نسخ الذكر' : 'Dhikr copied to clipboard',
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAzkarOptionsSheet(AzkarItem item) {
    final isAr = TranslationService.isArabic;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Aya.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined, color: Aya.gold),
                title: Text(isAr ? "مشاركة كصورة" : "Share as Image"),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder: (_) => ShareCardDialog(
                      title: isAr ? 'ذكر ودعاء' : 'Dhikr',
                      categoryOrSource: item.reference,
                      mainText: item.arabic,
                      translationText: item.translation.isNotEmpty ? item.translation : null,
                      footnote: item.freeCount
                          ? item.reference
                          : '${item.count}x • ${item.reference}',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Aya.gold),
                title: Text(isAr ? "مشاركة كنص" : "Share Text"),
                onTap: () {
                  Navigator.pop(ctx);
                  SharePlus.instance.share(
                    ShareParams(
                      text: '${normaliseQuranicMarksForSharing(item.arabic)}\n\n${item.translation}\n\n— ${item.reference} • Al Nada App',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined, color: Aya.gold),
                title: Text(isAr ? "نسخ" : "Copy Text"),
                onTap: () {
                  Navigator.pop(ctx);
                  copyAyahToClipboard(item.arabic);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr ? 'تم نسخ الذكر' : 'Dhikr copied to clipboard',
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _decrementCount(String id, int originalMax) {
    final current = _countsCache[id] ?? originalMax;
    if (current > 0) {
      final newCount = current - 1;
      setState(() {
        _countsCache[id] = newCount;
      });
      _saveCounts();
      if (newCount == 0) {
        HapticFeedback.vibrate(); // Celebration vibration
      } else {
        HapticFeedback.lightImpact();
      }
    }
  }

  /// Free counters only go up. There is no target, so nothing is "done".
  void _incrementFreeCount(String id) {
    final next = (_countsCache[id] ?? 0) + 1;
    setState(() {
      _countsCache[id] = next;
    });
    _saveCounts();
    HapticFeedback.selectionClick();
  }

  /// Back to zero, from the reset control above the free counter.
  void _zeroFreeCount(String id) {
    setState(() {
      _countsCache[id] = 0;
    });
    _saveCounts();
    HapticFeedback.mediumImpact();
  }

  void _resetAzkarTab(List<AzkarItem> items) {
    setState(() {
      for (var item in items) {
        _countsCache[item.id] = item.startCount;
      }
    });
    _saveCounts();
    HapticFeedback.mediumImpact();
  }

  String _getTabProgress(List<AzkarItem> items) {
    int completed = 0;
    for (var item in items) {
      final current = _countsCache[item.id] ?? item.count;
      if (current == 0) {
        completed++;
      }
    }
    return "$completed/${items.length}";
  }

  /// One category tab: the label, and under it the progress or the count.
  /// The index is passed in so the tab order lives in one list, not in sixteen
  /// separate `_tabController.index == n` checks.
  Widget _azkarTab({
    required int index,
    required String label,
    /// The tab's own progress line, or null for a tab that shows no count.
    String? badge,
    bool withAddIcon = false,
  }) {
    return Tab(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (withAddIcon)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.add_circle,
                  size: 14,
                  color: Aya.gold,
                ),
                const SizedBox(width: 3),
                Text(label),
              ],
            )
          else
            Text(label),
          if (badge != null && badge.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              badge,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: _tabController.index == index
                    ? Aya.gold
                    : Aya.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      // This screen is hosted four ways: pushed as a route of its own, inside a
      // Scaffold on the dashboard, inside one on the more tab, and as a tab body
      // under a Scaffold with no app bar. None of those insets the top, so the
      // inset is taken here, once, and the chip row stops drawing under the
      // clock. Bottom is left alone: every host already sits above the nav bar.
      child: SafeArea(
        bottom: false,
        child: Column(
        children: [
          // Language Option Chips
          Padding(
            key: const Key('azkar-toolbar'),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Row(
              children: [
                FilterChip(
                  label: Text(
                    TranslationService.isArabic
                        ? "إظهار الترجمة"
                        : "Show Translation",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _showTranslation
                          ? Aya.ground
                          : (Theme.of(context).textTheme.bodyMedium?.color ??
                                    Aya.textPrimary)
                                .withValues(alpha: 0.7),
                    ),
                  ),
                  selected: _showTranslation,
                  selectedColor: Aya.gold,
                  checkmarkColor: Aya.ground,
                  onSelected: (val) {
                    setState(() {
                      _showTranslation = val;
                    });
                    widget.storage.setBool('azkar_show_translation', val);
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(
                    TranslationService.isArabic
                        ? "النطق اللاتيني"
                        : "Transliteration",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _showTransliteration
                          ? Aya.ground
                          : (Theme.of(context).textTheme.bodyMedium?.color ??
                                    Aya.textPrimary)
                                .withValues(alpha: 0.7),
                    ),
                  ),
                  selected: _showTransliteration,
                  selectedColor: Aya.gold,
                  checkmarkColor: Aya.ground,
                  onSelected: (val) {
                    setState(() {
                      _showTransliteration = val;
                    });
                    widget.storage.setBool('azkar_show_transliteration', val);
                  },
                ),
              ],
            ),
          ),
          // Category Tabs
          Container(
            height: 56,
            margin: const EdgeInsets.only(top: 4),
            child: TabBar(
              controller: _tabController,
              indicatorColor: Aya.gold,
              labelColor: Aya.gold,
              unselectedLabelColor: Aya.textTertiary,
              isScrollable: true,
              physics: const BouncingScrollPhysics(),
              tabs: [
                _azkarTab(
                  index: 0,
                  label: TranslationService.t('morning'),
                  badge: _getTabProgress(AzkarData.morning),
                ),
                _azkarTab(
                  index: 1,
                  label: TranslationService.t('evening'),
                  badge: _getTabProgress(AzkarData.evening),
                ),
                _azkarTab(
                  index: 2,
                  label: TranslationService.t('post_prayer'),
                  badge: _getTabProgress(AzkarData.postPrayer),
                ),
                _azkarTab(
                  index: 3,
                  label: TranslationService.isArabic ? "الصلاة" : "Salah",
                  badge: _getTabProgress(AzkarData.salahSpecific),
                ),
                _azkarTab(
                  index: 4,
                  label: TranslationService.t('daily_duas'),
                  badge: _getTabProgress(AzkarData.daily),
                ),
                _azkarTab(
                  index: 5,
                  label: TranslationService.isArabic ? "النوم والاستيقاظ" : "Sleep & Waking",
                  badge: _getTabProgress(AzkarData.sleepWaking),
                ),
                // No count on this tab. How many names a list holds is a
                // claim of its own, and this page does not make it.
                _azkarTab(
                  index: 6,
                  label: TranslationService.isArabic ? "أسماء الله" : "Allah's Names",
                ),
                _azkarTab(
                  index: 7,
                  label: TranslationService.isArabic ? "التوبة والاستغفار" : "Forgiveness",
                  badge: _getTabProgress(AzkarData.forgivenessTawbah),
                ),
                _azkarTab(
                  index: 8,
                  label: TranslationService.isArabic ? "الهم والكرب" : "Distress",
                  badge: _getTabProgress(AzkarData.calamityDistress),
                ),
                _azkarTab(
                  index: 9,
                  label: TranslationService.isArabic ? "الرقية والحفظ" : "Protection",
                  badge: _getTabProgress(AzkarData.protectionRuqyah),
                ),
                _azkarTab(
                  index: 10,
                  label: TranslationService.isArabic ? "المرض والعيادة" : "Illness & Visiting",
                  badge: _getTabProgress(AzkarData.illnessVisiting),
                ),
                _azkarTab(
                  index: 11,
                  label: TranslationService.isArabic ? "المطر والاستسقاء" : "Rain",
                  badge: _getTabProgress(AzkarData.rainIstisqa),
                ),
                _azkarTab(
                  index: 12,
                  label: TranslationService.isArabic ? "الدعاء للمتوفين" : "For the departed",
                  badge: '${AzkarData.parentsDuas.length}',
                ),
                _azkarTab(
                  index: 13,
                  label: TranslationService.isArabic ? "المقابر" : "The graves",
                  badge: '${AzkarData.maqabir.length}',
                ),
                _azkarTab(
                  index: 14,
                  label: TranslationService.isArabic ? "أدعية رمضان" : "Ramadan",
                  badge: '${AzkarData.ramadanDuas.length}',
                ),
                _azkarTab(
                  index: 15,
                  label: TranslationService.isArabic ? "أذكاري" : "My Azkar",
                  badge: '${_myAzkar.length}',
                  withAddIcon: true,
                ),
              ],
            ),
          ),

          // Tab views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildAzkarList(AzkarData.morning, theme),
                _buildAzkarList(AzkarData.evening, theme),
                _buildAzkarList(AzkarData.postPrayer, theme),
                _buildSalahTab(theme),
                _buildAzkarList(AzkarData.daily, theme),
                _buildAzkarList(AzkarData.sleepWaking, theme),
                _buildNamesTab(theme),
                _buildAzkarList(AzkarData.forgivenessTawbah, theme),
                _buildAzkarList(AzkarData.calamityDistress, theme),
                _buildAzkarList(AzkarData.protectionRuqyah, theme),
                _buildAzkarList(AzkarData.illnessVisiting, theme),
                _buildAzkarList(AzkarData.rainIstisqa, theme),
                _buildAzkarList(AzkarData.parentsDuas, theme),
                _buildAzkarList(AzkarData.maqabir, theme),
                _buildAzkarList(AzkarData.ramadanDuas, theme),
                _buildMyAzkarList(theme),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildSalahTab(ThemeData theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SalahGuideScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Aya.gold,
                foregroundColor: Aya.ground,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                TranslationService.isArabic
                    ? "وضع الصلاة: خطوة بخطوة"
                    : "Prayer mode: step by step",
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        Expanded(child: _buildAzkarList(AzkarData.salahSpecific, theme)),
      ],
    );
  }

  /// The short line under a dhikr: when it is said, how many times, and for
  /// the Ramadan duas the occasion the Prophet ﷺ said it.
  ///
  /// It deliberately does not use Amiri. The dhikr itself is Amiri; this is the
  /// app's default sans, smaller, italic and muted, in the app's deep green, so
  /// it reads as an aside and never as part of the dhikr.
  Widget _buildExplainLine(AzkarItem item, ThemeData theme) {
    final isAr = TranslationService.isArabic;
    final parts = <String>[];
    if (item.when.isNotEmpty) {
      parts.add('${isAr ? 'يُقال' : 'Said'}: ${item.when}');
    }
    if (item.howMany.isNotEmpty) {
      parts.add('${isAr ? 'العدد' : 'Times'}: ${item.howMany}');
    }
    if (item.occasion.isNotEmpty) {
      parts.add('${isAr ? 'المناسبة' : 'Occasion'}: ${item.occasion}');
    }
    if (parts.isEmpty) return const SizedBox.shrink();

    final accent = theme.brightness == Brightness.dark
        ? Aya.goldMid
        : Aya.goldDim;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.info_outline, size: 13, color: accent),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              parts.join(' · '),
              textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
              textAlign: isAr ? TextAlign.right : TextAlign.left,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.6,
                fontWeight: FontWeight.w500,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A counter with no target: tap anywhere on the card to add one, and a
  /// reset control above it. The number is scaled down so 100000 still fits.
  Widget _freeCounter(AzkarItem item, int current) {
    final isAr = TranslationService.isArabic;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        GestureDetector(
          onTap: () => _zeroFreeCount(item.id),
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Aya.gold.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.restart_alt, size: 12, color: Aya.gold),
                const SizedBox(width: 4),
                Text(
                  isAr ? 'تصفير' : 'Reset',
                  style: const TextStyle(
                    color: Aya.gold,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: isAr ? 'أضف ذكرًا' : 'Add a dhikr',
          child: GestureDetector(
            onTap: () => _incrementFreeCount(item.id),
            behavior: HitTestBehavior.opaque,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Aya.gold,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add, size: 14, color: Aya.ground),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 84),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$current',
                        style: const TextStyle(
                          color: Aya.ground,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAzkarList(List<AzkarItem> list, ThemeData theme) {
    return Column(
      children: [
        // Tab Actions (Reset button)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _resetAzkarTab(list),
                icon: const Icon(
                  Icons.restore,
                  size: 16,
                  color: Aya.gold,
                ),
                label: Text(
                  TranslationService.t('reset_counts'),
                  style: const TextStyle(
                    color: Aya.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 85),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final item = list[index];
              final currentCount = _countsCache[item.id] ?? item.startCount;
              // A free counter has no target, so it is never "done".
              final isDone = !item.freeCount && currentCount == 0;

              return GestureDetector(
                onLongPress: () => _showAzkarOptionsSheet(item),
                // A free counter counts from anywhere on the card. The
                // reset chip keeps its own detector and wins the arena,
                // so a reset never double-counts.
                onTap: item.freeCount
                    ? () => _incrementFreeCount(item.id)
                    : null,
                child: Card(
                  color: isDone
                      ? Color.alphaBlend(
                          _doneGreen.withValues(alpha: 0.14),
                          theme.cardColor,
                        )
                      : theme.cardColor,
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card Top Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Aya.hairline),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    item.freeCount
                                        ? (TranslationService.isArabic
                                              ? 'بلا عدد محدد'
                                              : 'No fixed number')
                                        : "${TranslationService.t('read')} ${item.count} ${TranslationService.t('times')}",
                                    style: const TextStyle(
                                      color: Aya.textSecondary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (isDone) ...[
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.check_circle,
                                      size: 12,
                                      color: _doneInk(theme),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            // Free counter: only goes up, no target, zeroed
                            // from its own control above it.
                            if (item.freeCount)
                              _freeCounter(item, currentCount)
                            // Interactive decrement counter
                            else
                              ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isDone
                                    ? Aya.goldMid
                                    : Aya.gold,
                                foregroundColor: isDone
                                    ? Theme.of(context).textTheme.bodyLarge?.color
                                    : Aya.ground,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: Icon(
                                isDone ? Icons.check : Icons.fingerprint,
                                size: 14,
                              ),
                              label: Text(
                                isDone
                                    ? TranslationService.t('done')
                                    : "$currentCount ${TranslationService.t('remaining')}",
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: isDone
                                  ? null
                                  : () => _decrementCount(item.id, item.count),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Arabic text (Right Aligned)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            item.arabic,
                            textDirection: TextDirection.rtl,
                            style: Aya.scripture(
                              item.arabic,
                              const TextStyle(
                                fontSize: 22,
                                height: 1.8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        _buildExplainLine(item, theme),
                        const SizedBox(height: 16),
                        if ((_showTransliteration &&
                                item.transliteration.isNotEmpty) ||
                            (_showTranslation &&
                                item.translation.isNotEmpty)) ...[
                          Divider(
                            color: Theme.of(
                              context,
                            ).dividerColor.withValues(alpha: 0.1),
                          ),
                          const SizedBox(height: 8),
                        ],
                        // Transliteration (Italicized)
                        if (_showTransliteration &&
                            item.transliteration.isNotEmpty) ...[
                          Text(
                            item.transliteration,
                            style: TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: Aya.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        // English Translation
                        if (_showTranslation && item.translation.isNotEmpty) ...[
                          Text(
                            item.translation,
                            style: TextStyle(
                              fontSize: 13,
                              color: Aya.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        // Reference citation
                        Text(
                          "${TranslationService.isArabic ? 'المصدر' : 'Source'}: ${localizeReference(item.reference)}",
                          style: TextStyle(
                            fontSize: 10,
                            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 
                              0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNamesTab(ThemeData theme) {
    return Column(
      children: [
        // Tab Actions (Reset button), matching the azkar tabs.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: _resetReadNames,
                icon: const Icon(Icons.restore, size: 16, color: Aya.gold),
                label: Text(
                  TranslationService.t('reset_counts'),
                  style: const TextStyle(
                    color: Aya.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildNamesOfAllahGrid(theme)),
      ],
    );
  }

  Widget _buildNamesOfAllahGrid(ThemeData theme) {
    final list = NamesOfAllahData.names;
    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 85),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.0,
      ),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        final isRead = _readNames.contains(item.number);
        return Card(
          color: isRead
              ? Color.alphaBlend(
                  _doneGreen.withValues(alpha: 0.16),
                  theme.cardColor,
                )
              : theme.cardColor,
          elevation: 2,
          child: InkWell(
            onTap: () => _toggleNameRead(item.number),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Aya.gold.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "#${item.number}",
                          style: const TextStyle(
                            color: Aya.gold,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (isRead)
                        Icon(
                          Icons.check_circle,
                          size: 14,
                          color: _doneInk(theme),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    item.arabic,
                    textAlign: TextAlign.center,
                    style: Aya.scripture(
                      item.arabic,
                      const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Aya.gold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (_showTransliteration)
                    Text(
                      item.transliteration,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: theme.textTheme.bodyMedium?.color?.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  if (_showTranslation) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.translation,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.textTheme.bodyMedium?.color?.withValues(
                          alpha: 0.8,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMyAzkarList(ThemeData theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (_myAzkar.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    setState(() => _myAzkar.clear());
                    _saveMyAzkar();
                  },
                  icon: const Icon(Icons.delete_sweep, size: 16, color: Aya.danger),
                  label: Text(
                    TranslationService.isArabic ? "مسح الكل" : "Clear All",
                    style: const TextStyle(color: Aya.danger, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                )
              else const SizedBox.shrink(),
              TextButton.icon(
                onPressed: _addMyAzkar,
                icon: const Icon(Icons.add_circle, size: 16, color: Aya.gold),
                label: Text(
                  TranslationService.isArabic ? "أضف ذكر" : "Add Dhikr",
                  style: const TextStyle(color: Aya.gold, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        if (_myAzkar.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bookmark_add_outlined, size: 64, color: Aya.textSecondary),
                  const SizedBox(height: 16),
                  Text(
                    TranslationService.isArabic ? "لا يوجد أذكار مخصصة" : "No custom adhkar yet",
                    style: TextStyle(fontSize: 16, color: Aya.textTertiary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    TranslationService.isArabic ? "اضغط على '+' لإضافة ذكرك الخاص" : "Tap '+' to add your own dhikr",
                    style: TextStyle(fontSize: 13, color: Aya.textSecondary),
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 85),
              itemCount: _myAzkar.length,
              itemBuilder: (context, index) {
                final item = _myAzkar[index];
                final currentCount = _countsCache[item.id] ?? item.count;
                final isDone = currentCount == 0;

                return GestureDetector(
                  onLongPress: () => _showMyAzkarOptionsSheet(index, item),
                  child: Card(
                    color: theme.cardColor,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Card Top Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Aya.gold.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  "${TranslationService.t('read')} ${item.count} ${TranslationService.t('times')}",
                                  style: const TextStyle(
                                    color: Aya.gold,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              // Interactive decrement counter
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDone
                                      ? Aya.goldMid
                                      : Aya.gold,
                                  foregroundColor: isDone
                                      ? Theme.of(context).textTheme.bodyLarge?.color
                                      : Aya.ground,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: Icon(
                                  isDone ? Icons.check : Icons.fingerprint,
                                  size: 14,
                                ),
                                label: Text(
                                  isDone
                                      ? TranslationService.t('done')
                                      : "$currentCount ${TranslationService.t('remaining')}",
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onPressed: isDone
                                    ? null
                                    : () => _decrementCount(item.id, item.count),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Arabic text (Right Aligned)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              item.arabic,
                              textDirection: TextDirection.rtl,
                              style: Aya.scripture(
                                item.arabic,
                                const TextStyle(
                                  fontSize: 22,
                                  height: 1.8,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          if ((_showTransliteration && item.transliteration.isNotEmpty) ||
                              (_showTranslation && item.translation.isNotEmpty)) ...[
                            Divider(
                              color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                            ),
                            const SizedBox(height: 8),
                          ],

                          // Transliteration
                          if (_showTransliteration && item.transliteration.isNotEmpty) ...[
                            Text(
                              item.transliteration,
                              style: TextStyle(
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                                color: Aya.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Translation
                          if (_showTranslation && item.translation.isNotEmpty) ...[
                            Text(
                              item.translation,
                              style: TextStyle(
                                fontSize: 13,
                                color: Aya.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Source Citation
                          Text(
                            "${TranslationService.isArabic ? 'المصدر' : 'Source'}: ${item.reference.isNotEmpty ? localizeReference(item.reference) : (TranslationService.isArabic ? 'أذكار مخصصة' : 'Custom Dhikr')}",
                            style: TextStyle(
                              fontSize: 10,
                              color: Aya.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
