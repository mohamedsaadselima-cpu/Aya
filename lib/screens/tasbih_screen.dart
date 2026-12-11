import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/storage_service.dart';
import '../utils/tasbih_input.dart';
import '../theme/aya_design.dart';
import '../widgets/tasbih_share_card.dart';
import '../widgets/aya_tasbih_counter.dart';
import '../widgets/aya_tasbih_orbit.dart';

class TasbihScreen extends StatefulWidget {
  final StorageService storage;

  const TasbihScreen({super.key, required this.storage});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _bounceController;
  late Animation<double> _scaleAnimation;
  int _count = 0;
  int _target = 33;

  /// The card that gets captured and shared on a long press. It exists only
  /// while a share is being prepared: the screen's own tree is not changed by
  /// having the feature.
  final GlobalKey _shareCardKey = GlobalKey();
  bool _preparingShare = false;
  String _arabicText = 'سُبْحَانَ ٱللَّهِ';
  String _currentDhikrName = 'SubhanAllah';
  String _currentDhikrLabel = 'سبحان الله';
  String _currentDhikrKey = 'SubhanAllah';
  bool _loading = true;
  bool _switching = false;

  String _keyFor(Map<String, dynamic> item) =>
      item['id'] == null ? item['name'] as String : 'custom:${item['id']}';

  String get _countKey => 'tasbih_count_$_currentDhikrKey';

  Map<String, dynamic>? get _activeCustom {
    for (final item in _presets) {
      if (item['id'] != null && _keyFor(item) == _currentDhikrKey) {
        return item;
      }
    }
    return null;
  }

  void _applyItem(Map<String, dynamic> item) {
    _currentDhikrKey = _keyFor(item);
    _currentDhikrName = item['name'] as String;
    // The name is the identity a count is stored under and must not change;
    // the label is what the screen shows, and the app is Arabic only.
    _currentDhikrLabel = (item['label'] as String?) ?? _currentDhikrName;
    _arabicText = item['arabic'] as String? ?? '';
    final target = item['target'] as int? ?? 33;
    _target = target > 0 ? target : 33;
    _count = widget.storage.getInt(_countKey, defaultValue: 0);
    if (_count < 0) _count = 0;
  }

  List<Map<String, dynamic>> _presets = [];
  final Map<String, GlobalKey> _chipKeys = <String, GlobalKey>{};
  Timer? _debouncer;

  GlobalKey _chipKeyFor(String key) =>
      _chipKeys.putIfAbsent(key, () => GlobalKey());

  /// The dhikr chips scroll sideways, so the selected one can sit half off
  /// screen with only its checkmark showing. Bring it fully into view once the
  /// row has laid out.
  void _revealSelectedChip() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final chipContext = _chipKeys[_currentDhikrKey]?.currentContext;
      if (chipContext == null) return;
      unawaited(Scrollable.ensureVisible(chipContext, alignment: 0.5));
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _presets = [
      {
        'name': 'SubhanAllah',
        'label': 'سبحان الله',
        'labelTashkeel': 'سُبْحَانَ ٱللَّهِ',
        'arabic': 'سُبْحَانَ ٱللَّهِ',
        'target': 33,
      },
      {
        'name': 'Alhamdulillah',
        'label': 'الحمد لله',
        'labelTashkeel': 'ٱلْحَمْدُ لِلَّهِ',
        'arabic': 'ٱلْحَمْدُ لِلَّهِ',
        'target': 33,
      },
      {
        'name': 'Allahu Akbar',
        'label': 'الله أكبر',
        'labelTashkeel': 'ٱللَّهُ أَكْبَرُ',
        'arabic': 'ٱللَّهُ أَكْبَرُ',
        'target': 34,
      },
      {
        'name': 'Astaghfirullah',
        'label': 'أستغفر الله',
        'labelTashkeel': 'أَسْتَغْفِرُ ٱللَّهَ',
        'arabic': 'أَسْتَغْفِرُ ٱللَّهَ',
        'target': 100,
      },
      {
        'name': 'La ilaha illallah',
        'label': 'لا إله إلا الله',
        'labelTashkeel': 'لَا إِلَٰهَ إِلَّا ٱللَّهُ',
        'arabic': 'لَا إِلَٰهَ إِلَّا ٱللَّهُ',
        'target': 100,
      },
    ];
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 70),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.94).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeOutCubic),
    );

    _syncAndLoadPresets();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncCountFromWidget());
    }
  }

  Future<void> _syncCountFromWidget() async {
    if (_loading || _switching) return;
    try {
      await StorageService.prefs.reload();
    } catch (_) {}
    // The home-screen widget can switch the active dhikr while the app is in
    // the background. Adopt that choice before comparing counts.
    final diskKey = widget.storage.getString('active_dhikr_key');
    if (mounted && diskKey.isNotEmpty && diskKey != _currentDhikrKey) {
      for (final item in _presets) {
        if (_keyFor(item) == diskKey) {
          setState(() => _applyItem(item));
          return;
        }
      }
    }
    final diskCount = widget.storage.getInt(_countKey, defaultValue: _count);
    if (mounted && diskCount != _count) {
      setState(() => _count = diskCount);
    }
  }

  Future<void> _syncAndLoadPresets() async {
    try {
      await StorageService.prefs.reload();
    } catch (_) {}
    await _loadPresets();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debouncer?.cancel();
    if (!_loading) unawaited(widget.storage.setInt(_countKey, _count));
    _bounceController.dispose();
    super.dispose();
  }

  Future<void> _loadPresets() async {
    final List<Map<String, dynamic>> standard = [
      {
        'name': 'SubhanAllah',
        'label': 'سبحان الله',
        'labelTashkeel': 'سُبْحَانَ ٱللَّهِ',
        'arabic': 'سُبْحَانَ ٱللَّهِ',
        'target': 33,
      },
      {
        'name': 'Alhamdulillah',
        'label': 'الحمد لله',
        'labelTashkeel': 'ٱلْحَمْدُ لِلَّهِ',
        'arabic': 'ٱلْحَمْدُ لِلَّهِ',
        'target': 33,
      },
      {
        'name': 'Allahu Akbar',
        'label': 'الله أكبر',
        'labelTashkeel': 'ٱللَّهُ أَكْبَرُ',
        'arabic': 'ٱللَّهُ أَكْبَرُ',
        'target': 34,
      },
      {
        'name': 'Astaghfirullah',
        'label': 'أستغفر الله',
        'labelTashkeel': 'أَسْتَغْفِرُ ٱللَّهَ',
        'arabic': 'أَسْتَغْفِرُ ٱللَّهَ',
        'target': 100,
      },
      {
        'name': 'La ilaha illallah',
        'label': 'لا إله إلا الله',
        'labelTashkeel': 'لَا إِلَٰهَ إِلَّا ٱللَّهُ',
        'arabic': 'لَا إِلَٰهَ إِلَّا ٱللَّهُ',
        'target': 100,
      },
    ];

    try {
      final custom = await widget.storage.getCustomDhikrs();
      // Keep the old shared snapshot once. Past duplicate-name counts cannot
      // be separated retroactively; all future writes use the database ID.
      for (final item in custom) {
        final key = 'tasbih_count_${_keyFor(item)}';
        if (!StorageService.prefs.containsKey(key)) {
          final legacy = widget.storage.getInt(
            'tasbih_count_${item['name']}',
            defaultValue: 0,
          );
          await widget.storage.setInt(key, legacy < 0 ? 0 : legacy);
        }
      }
      if (!mounted) return;
      final all = [...standard, ...custom];
      final activeKey = widget.storage.getString('active_dhikr_key');
      final legacyName = widget.storage.getString(
        'active_dhikr_name',
        defaultValue: 'SubhanAllah',
      );
      final active = all.firstWhere(
        (p) => activeKey.isNotEmpty
            ? _keyFor(p) == activeKey
            : p['name'] == legacyName,
        orElse: () => all.first,
      );
      setState(() {
        _presets = all;
        _applyItem(active);
        _loading = false;
      });
      _revealSelectedChip();
      await _persistSelection();
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showStorageError();
    }
  }

  Future<void> _persistSelection() async {
    await widget.storage.setString('active_dhikr_key', _currentDhikrKey);
    await widget.storage.setString('active_dhikr_name', _currentDhikrName);
    await _updateWidgetData();
  }

  Future<void> _selectDhikr(Map<String, dynamic> item) async {
    if (_switching) return;
    _switching = true;
    try {
      _debouncer?.cancel();
      await widget.storage.setInt(_countKey, _count);
      if (!mounted) return;
      setState(() => _applyItem(item));
      await _persistSelection();
      HapticFeedback.mediumImpact();
    } catch (_) {
      if (mounted) _showStorageError();
    } finally {
      _switching = false;
    }
  }

  void _showStorageError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تعذر حفظ التغييرات. حاول مرة أخرى.')),
    );
  }

  void _saveCountDebounced() {
    _debouncer?.cancel();
    _debouncer = Timer(const Duration(milliseconds: 500), () {
      widget.storage.setInt(_countKey, _count);
      _updateWidgetData();
    });
  }

  void _increment() {
    if (_switching || _loading) return;
    setState(() {
      _count++;
    });
    _saveCountDebounced();

    if (_count == _target) {
      HapticFeedback.vibrate(); // Long vibrate on target reached
      _showTargetReachedNotification();
    } else {
      HapticFeedback.lightImpact(); // Soft click feel
    }
  }

  void _reset() {
    if (_switching || _loading) return;
    unawaited(
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            "إعادة تعيين العداد؟",
            style: TextStyle(color: Aya.gold, fontWeight: FontWeight.bold),
          ),
          content: Text("هل أنت متأكد من رغبتك في تصفير عداد الذكر الحالي؟"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'إلغاء',
                style: TextStyle(
                  color:
                      (Theme.of(context).textTheme.bodyMedium?.color ??
                              Aya.textPrimary)
                          .withValues(alpha: 0.7),
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Aya.danger),
              onPressed: () {
                Navigator.pop(dialogContext);
                _debouncer?.cancel();
                // Save to daily history before resetting
                if (_count > 0) {
                  final today = DateTime.now().toIso8601String().substring(
                    0,
                    10,
                  );
                  final key = 'tasbih_history_$today';
                  final current = jsonDecode(
                    widget.storage.getString(key, defaultValue: '[]'),
                  );
                  current.add({
                    'dhikr': _arabicText,
                    'count': _count,
                    'time': DateTime.now().toIso8601String(),
                  });
                  widget.storage.setString(key, jsonEncode(current));
                }
                setState(() {
                  _count = 0;
                });
                HapticFeedback.heavyImpact();
                widget.storage.setInt(_countKey, 0);
                _updateWidgetData();
              },
              child: Text("تصفير"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateWidgetData() async {
    await widget.storage.setString('widget_tasbih_count_key', _countKey);
    await widget.storage.setString('widget_tasbih_dhikr', _arabicText);
    await widget.storage.setInt('widget_tasbih_count', _count);
    await widget.storage.setInt('widget_tasbih_target', _target);
    // Dhikr list for the widget's own picker (works offline, plain prefs).
    await widget.storage.setString(
      'widget_tasbih_list',
      jsonEncode([
        for (final p in _presets)
          {
            'key': _keyFor(p),
            'name': p['name'],
            'arabic': p['arabic'] ?? '',
            'target': (p['target'] as int? ?? 33) > 0
                ? (p['target'] as int? ?? 33)
                : 33,
          },
      ]),
    );
    try {
      const platform = MethodChannel('com.quran.aya/system');
      await platform.invokeMethod('updateWidget');
    } catch (_) {}
  }

  void _showTargetReachedNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        // The label sits on its own line, so a long one cannot push the
        // sentence's punctuation out of order.
        content: Text(
          'تم الوصول للهدف $_target\n$_currentDhikrLabel',
          style: TextStyle(color: Aya.textPrimary),
        ),
        backgroundColor: Color.alphaBlend(Aya.cardFill, Aya.ground),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Aya.radiusRow),
          side: BorderSide(color: Aya.hairline, width: 1),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _showCustomDhikrDialog({Map<String, dynamic>? item}) async {
    if (_switching || _loading) return;
    final editing = item != null;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: item?['name'] as String?,
    );
    final arabicController = TextEditingController(
      text: item?['arabic'] as String?,
    );
    final targetController = TextEditingController(
      text: (item?['target'] ?? 100).toString(),
    );
    var saving = false;
    try {
      final route = DialogRoute<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            final isArabic = true;
            String? requiredText(String? value) =>
                value == null || value.trim().isEmpty
                ? ('هذا الحقل مطلوب')
                : null;
            return PopScope(
              canPop: !saving,
              child: AlertDialog(
                title: Text(editing ? ('تعديل الذكر') : 'إضافة ذكر مخصص'),
                content: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          enabled: !saving,
                          validator: requiredText,
                          decoration: InputDecoration(
                            labelText: 'اسم الذكر (بالإنكليزية)',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: arabicController,
                          enabled: !saving,
                          validator: requiredText,
                          textDirection: TextDirection.rtl,
                          keyboardType: TextInputType.multiline,
                          minLines: 3,
                          maxLines: 8,
                          decoration: InputDecoration(
                            labelText: 'النص العربي (اختياري)',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: targetController,
                          enabled: !saving,
                          keyboardType: TextInputType.number,
                          textDirection: TextDirection.ltr,
                          validator: (value) =>
                              parseTasbihTarget(value ?? '') == null
                              ? ('أدخل عددًا صحيحًا من 1 إلى $maxTasbihTarget')
                              : null,
                          decoration: InputDecoration(labelText: 'المطلوب'),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: Text('إلغاء'),
                  ),
                  ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setDialogState(() => saving = true);
                            try {
                              final name = nameController.text.trim();
                              final arabic = arabicController.text.trim();
                              final target = parseTasbihTarget(
                                targetController.text,
                              )!;
                              if (item != null) {
                                await widget.storage.updateCustomDhikr(
                                  item['id'] as String,
                                  name,
                                  arabic,
                                  target,
                                );
                              } else {
                                await widget.storage.addCustomDhikr(
                                  name,
                                  arabic,
                                  target,
                                );
                              }
                              // Keep the count unchanged when editing, even if the
                              // target is lower. Targets are goals, not count limits.
                              _debouncer?.cancel();
                              await widget.storage.setInt(_countKey, _count);
                              await _loadPresets();
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                            } catch (_) {
                              if (!context.mounted) return;
                              setDialogState(() => saving = false);
                              if (mounted) _showStorageError();
                            }
                          },
                    child: Text(editing ? ('حفظ') : 'إضافة'),
                  ),
                ],
              ),
            );
          },
        ),
      );
      await Navigator.of(context).push(route);
      await route.completed;
    } finally {
      nameController.dispose();
      arabicController.dispose();
      targetController.dispose();
    }
  }

  Future<void> _deleteCustomDhikr(Map<String, dynamic> item) async {
    if (_switching || _loading) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('حذف الذكر؟'),
        content: Text(
          'هل تريد حذف "${item['name']}" وعداد هذا الذكر؟ لا يمكن التراجع عن الحذف.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _loading = true);
    try {
      _debouncer?.cancel();
      await widget.storage.setInt(_countKey, _count);
      await widget.storage.deleteCustomDhikr(item['id'] as String);
      await widget.storage.remove('tasbih_count_${_keyFor(item)}');
      // A missing active ID falls back to the first built-in, never to an
      // unrelated entry with the same name. This also refreshes the widget.
      await _loadPresets();
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        _showStorageError();
      }
    }
  }

  /// How wide a custom dhikr's name may be drawn on its chip: one and a half
  /// times the label of the widest standard chip, at the current text size.
  ///
  /// The strip is one row, so a long custom name has nowhere to wrap, and
  /// letting it take whatever width it wants would push the dhikr chips beside
  /// it off the screen. The limit is relative to the standard chips so it
  /// follows the font and the system text size instead of guessing a number,
  /// and it leaves a custom name enough room to read and to be told apart from
  /// another custom one. Past that it ends in an ellipsis; the full name is
  /// drawn under the orbit.
  double _customLabelCap(ThemeData theme) {
    // Measured at the weight the strip draws its unselected chips in. The
    // selected chip is bold and a little wider, and it is never capped, so it
    // cannot be the one that gets cut.
    final style = theme.chipTheme.labelStyle ?? theme.textTheme.labelLarge;
    final scaler = MediaQuery.textScalerOf(context);
    var widest = 0.0;
    for (final preset in _presets) {
      // Only the standard set defines the size; custom names are what get cut.
      if (preset['id'] != null) continue;
      final label =
          (preset['labelTashkeel'] as String?) ??
          (preset['label'] as String?) ??
          preset['name'] as String;
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: TextDirection.rtl,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    return widest <= 0 ? 160 : widest * 1.5;
  }

  Widget _presetChip(
    Map<String, dynamic> preset,
    ThemeData theme, {
    double? labelMaxWidth,
  }) {
    final isSelected = _keyFor(preset) == _currentDhikrKey;
    final label = Text(
      (preset['labelTashkeel'] as String?) ??
          (preset['label'] as String?) ??
          preset['name'] as String,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: isSelected ? Aya.primary : theme.textTheme.bodyMedium?.color,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
    return GestureDetector(
      key: _chipKeyFor(_keyFor(preset)),
      onLongPress: preset['id'] == null
          ? null
          : () => _deleteCustomDhikr(preset),
      child: ChoiceChip(
        selectedColor: Aya.primary.withValues(alpha: 0.2),
        disabledColor: theme.cardColor,
        label: labelMaxWidth == null
            ? label
            : ConstrainedBox(
                constraints: BoxConstraints(maxWidth: labelMaxWidth),
                child: label,
              ),
        selected: isSelected,
        onSelected: (val) {
          if (val) _selectDhikr(preset);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'المسبحة الرقمية',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Filled, so the screen keeps the whole height it had before the
          // share card was added beside it.
          Positioned.fill(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) {
                      // Adapt layout for mobile sizes
                      final isCompact = constraints.maxHeight < 550;
                      final customLabelCap = _customLabelCap(theme);

                      return SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              // One row that scrolls sideways, not a wrapping
                              // row: every dhikr keeps its own place and its own
                              // size, and the strip never grows into a second
                              // line. The selected chip is scrolled back into
                              // view by _revealSelectedChip, and the two edges
                              // dissolve into the ground rather than cutting a
                              // chip mid-word, which reads as a clipped tab.
                              Stack(
                                children: [
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        for (final preset in _presets) ...[
                                          _presetChip(
                                            preset,
                                            theme,
                                            labelMaxWidth: preset['id'] == null
                                                ? null
                                                : customLabelCap,
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        ActionChip(
                                          avatar: Icon(
                                            Icons.add,
                                            size: 16,
                                            color: Aya.gold,
                                          ),
                                          label: Text('مخصص'),
                                          onPressed: () =>
                                              _showCustomDhikrDialog(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // The strip is wider than the screen. Its open
                                  // end fades into the ground so a chip is never
                                  // cut mid-word at the boundary, which reads as a
                                  // clipped tab. The start edge keeps its full chip,
                                  // so the selected dhikr is never washed out.
                                  PositionedDirectional(
                                    end: 0,
                                    top: 0,
                                    bottom: 0,
                                    width: 18,
                                    child: IgnorePointer(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin:
                                                AlignmentDirectional.centerEnd,
                                            end: AlignmentDirectional
                                                .centerStart,
                                            colors: <Color>[
                                              theme.scaffoldBackgroundColor,
                                              theme.scaffoldBackgroundColor
                                                  .withValues(alpha: 0),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_activeCustom != null)
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 8,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _showCustomDhikrDialog(
                                        item: _activeCustom!,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                      ),
                                      label: Text('تعديل'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _deleteCustomDhikr(_activeCustom!),
                                      icon: Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                      ),
                                      label: Text('حذف'),
                                    ),
                                  ],
                                ),
                              SizedBox(height: isCompact ? 16 : 40),

                              // Active Dhikr Texts
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                constraints: BoxConstraints(minHeight: 90),
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _arabicText,
                                      textDirection: TextDirection.rtl,
                                      softWrap: true,
                                      style: Aya.scripture(
                                        _arabicText,
                                        TextStyle(
                                          fontSize: 26,
                                          color: Aya.gold,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: isCompact ? 16 : 40),

                              // The orbit draws one bead per repetition and lights
                              // them as the count passes, so it shows real progress.
                              GestureDetector(
                                onTap: _increment,
                                // A long press shares the tasbih as an image. The tap
                                // stays the count: nothing about counting changes.
                                onLongPress: _shareTasbihImage,
                                child: Center(
                                  child: AyaTasbihOrbit(
                                    size: 300,
                                    count: _count,
                                    goal: _target,
                                    center: AyaTasbihCounter(
                                      count: _count,
                                      goal: _target,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: isCompact ? 16 : 40),

                              // Reset Action Button
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color:
                                        (Theme.of(
                                                  context,
                                                ).textTheme.bodyMedium?.color ??
                                                Aya.textPrimary)
                                            .withValues(alpha: 0.24),
                                  ),
                                  foregroundColor: Aya.textSecondary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                ),
                                icon: const Icon(Icons.refresh, size: 18),
                                label: Text('تصفير'),
                                onPressed: _reset,
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          // The share card is laid out and painted off the visible area for the
          // moment of the capture, then taken away again: it is never shown and
          // it leaves nothing behind in the screen.
          if (_preparingShare)
            Positioned(
              left: -4000,
              top: 0,
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  key: _shareCardKey,
                  child: TasbihShareCard(
                    dhikrLabel: _currentDhikrLabel,
                    count: _count,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// A long press on the tasbih shares it as an image.
  ///
  /// The image is drawn on the device from the card above: the dhikr, the count
  /// the reader has reached, and the app's name. Nothing is uploaded and no
  /// personal name is on it. The count is not touched and the press changes
  /// nothing on screen.
  Future<void> _shareTasbihImage() async {
    if (_loading || _switching || _preparingShare) return;
    HapticFeedback.mediumImpact();
    setState(() => _preparingShare = true);
    try {
      // Let the card be laid out and painted before it is captured.
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _shareCardKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/tasbih_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(path).writeAsBytes(byteData.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path, mimeType: 'image/png')],
          text: 'المسبحة الرقمية — تطبيق الندى',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('تعذر مشاركة الصورة')));
      }
    } finally {
      if (mounted) setState(() => _preparingShare = false);
    }
  }
}
