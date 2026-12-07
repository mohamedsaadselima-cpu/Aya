import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../utils/tasbih_input.dart';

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
  String _arabicText = 'سُبْحَانَ ٱللَّٰهِ';
  String _translationText = 'Glory be to Allah';
  String _currentDhikrName = 'SubhanAllah';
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
    _arabicText = item['arabic'] as String? ?? '';
    _translationText = item['translation'] as String? ?? '';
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
        'arabic': 'سُبْحَانَ ٱللَّٰهِ',
        'translation': 'Glory be to Allah',
        'target': 33,
      },
      {
        'name': 'Alhamdulillah',
        'arabic': 'ٱلْحَمْدُ لِلَّٰهِ',
        'translation': 'Praise be to Allah',
        'target': 33,
      },
      {
        'name': 'Allahu Akbar',
        'arabic': 'ٱللَّٰهُ أَكْبَرُ',
        'translation': 'Allah is the Greatest',
        'target': 34,
      },
      {
        'name': 'Astaghfirullah',
        'arabic': 'أَسْتَغْفِرُ ٱللَّٰهَ',
        'translation': 'I seek forgiveness from Allah',
        'target': 100,
      },
      {
        'name': 'La ilaha illallah',
        'arabic': 'لَا إِلَٰهَ إِلَّا ٱللَّٰهُ',
        'translation': 'There is no god but Allah',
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
        'arabic': 'سُبْحَانَ ٱللَّٰهِ',
        'translation': 'Glory be to Allah',
        'target': 33,
      },
      {
        'name': 'Alhamdulillah',
        'arabic': 'ٱلْحَمْدُ لِلَّٰهِ',
        'translation': 'Praise be to Allah',
        'target': 33,
      },
      {
        'name': 'Allahu Akbar',
        'arabic': 'ٱللَّٰهُ أَكْبَرُ',
        'translation': 'Allah is the Greatest',
        'target': 34,
      },
      {
        'name': 'Astaghfirullah',
        'arabic': 'أَسْتَغْفِرُ ٱللَّٰهَ',
        'translation': 'I seek forgiveness from Allah',
        'target': 100,
      },
      {
        'name': 'La ilaha illallah',
        'arabic': 'لَا إِلَٰهَ إِلَّا ٱللَّٰهُ',
        'translation': 'There is no god but Allah',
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
      SnackBar(
        content: Text(
          TranslationService.isArabic
              ? 'تعذر حفظ التغييرات. حاول مرة أخرى.'
              : 'Could not save changes. Please try again.',
        ),
      ),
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
    _bounceController
        .forward(from: 0.0)
        .then((_) => _bounceController.reverse());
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
          backgroundColor: Theme.of(context).cardColor,
          title: Text(
            TranslationService.isArabic
                ? "إعادة تعيين العداد؟"
                : "Reset Counter?",
            style: const TextStyle(
              color: Color(0xFFE5C158),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            TranslationService.isArabic
                ? "هل أنت متأكد من رغبتك في تصفير عداد الذكر الحالي؟"
                : "Are you sure you want to reset the counter for this Dhikr?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                TranslationService.t('cancel'),
                style: TextStyle(
                  color:
                      (Theme.of(context).textTheme.bodyMedium?.color ??
                              Colors.white)
                          .withValues(alpha: 0.7),
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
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
              child: Text(TranslationService.isArabic ? "تصفير" : "Reset"),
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
        content: Text(
          TranslationService.isArabic
              ? 'تم الوصول للهدف $_target لـ $_currentDhikrName!'
              : 'Target of $_target reached for $_currentDhikrName!',
        ),
        backgroundColor: Colors.green,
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
    final translationController = TextEditingController(
      text: item?['translation'] as String?,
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
            final isArabic = TranslationService.isArabic;
            String? requiredText(String? value) =>
                value == null || value.trim().isEmpty
                ? (isArabic ? 'هذا الحقل مطلوب' : 'This field is required')
                : null;
            return PopScope(
              canPop: !saving,
              child: AlertDialog(
                backgroundColor: Theme.of(context).cardColor,
                title: Text(
                  editing
                      ? (isArabic ? 'تعديل الذكر' : 'Edit Dhikr')
                      : TranslationService.t('add_custom_dhikr'),
                ),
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
                            labelText: TranslationService.t('dhikr_name'),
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
                            labelText: TranslationService.t('arabic_script'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: translationController,
                          enabled: !saving,
                          keyboardType: TextInputType.multiline,
                          minLines: 1,
                          maxLines: 5,
                          decoration: InputDecoration(
                            labelText: isArabic
                                ? 'الترجمة (اختياري)'
                                : 'Translation (Optional)',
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
                              ? (isArabic
                                    ? 'أدخل عددًا صحيحًا من 1 إلى $maxTasbihTarget'
                                    : 'Enter a whole number from 1 to $maxTasbihTarget')
                              : null,
                          decoration: InputDecoration(
                            labelText: TranslationService.t('target_count'),
                          ),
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
                    child: Text(TranslationService.t('cancel')),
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
                              final translation = translationController.text
                                  .trim();
                              final target = parseTasbihTarget(
                                targetController.text,
                              )!;
                              if (item != null) {
                                await widget.storage.updateCustomDhikr(
                                  item['id'] as String,
                                  name,
                                  arabic,
                                  translation,
                                  target,
                                );
                              } else {
                                await widget.storage.addCustomDhikr(
                                  name,
                                  arabic,
                                  translation,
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
                    child: Text(
                      editing
                          ? (isArabic ? 'حفظ' : 'Save')
                          : TranslationService.t('add'),
                    ),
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
      translationController.dispose();
      targetController.dispose();
    }
  }

  Future<void> _deleteCustomDhikr(Map<String, dynamic> item) async {
    if (_switching || _loading) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          TranslationService.isArabic ? 'حذف الذكر؟' : 'Delete Dhikr?',
        ),
        content: Text(
          TranslationService.isArabic
              ? 'هل تريد حذف "${item['name']}" وعداد هذا الذكر؟ لا يمكن التراجع عن الحذف.'
              : 'Delete "${item['name']}" and its counter? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(TranslationService.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(TranslationService.isArabic ? 'حذف' : 'Delete'),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progressPercent = (_count / _target).clamp(0.0, 1.0);
    // The target is a goal, not a cap: the count keeps going past it, so the
    // line under the number must stop reading like a limit once it is passed.
    final targetReached = _target > 0 && _count >= _target;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          TranslationService.t('digital_tasbih'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                // Adapt layout for mobile sizes
                final isCompact = constraints.maxHeight < 550;

                return SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        // Preset List (Horizontal selection)
                        SizedBox(
                          height: 48,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: _presets.length + 1,
                            itemBuilder: (context, index) {
                              if (index == _presets.length) {
                                return Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 8.0,
                                  ),
                                  child: ActionChip(
                                    avatar: const Icon(
                                      Icons.add,
                                      size: 16,
                                      color: Color(0xFFE5C158),
                                    ),
                                    label: Text(TranslationService.t('custom')),
                                    backgroundColor: theme.cardColor,
                                    onPressed: () => _showCustomDhikrDialog(),
                                  ),
                                );
                              }

                              final preset = _presets[index];
                              final isSelected =
                                  _keyFor(preset) == _currentDhikrKey;

                              return Padding(
                                key: _chipKeyFor(_keyFor(preset)),
                                padding: const EdgeInsetsDirectional.only(
                                  end: 8.0,
                                ),
                                child: GestureDetector(
                                  onLongPress: preset['id'] == null
                                      ? null
                                      : () => _deleteCustomDhikr(preset),
                                  child: ChoiceChip(
                                  selectedColor: const Color(
                                    0xFFE5C158,
                                  ).withValues(alpha: 0.2),
                                  disabledColor: theme.cardColor,
                                  label: Text(
                                    preset['name'],
                                    style: TextStyle(
                                      color: isSelected
                                          ? const Color(0xFFE5C158)
                                          : theme.textTheme.bodyMedium?.color,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  selected: isSelected,
                                  onSelected: (val) {
                                    if (val) _selectDhikr(preset);
                                  },
                                  ),
                                ),
                              );
                            },
                          ),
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
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: Text(
                                  TranslationService.isArabic
                                      ? 'تعديل'
                                      : 'Edit',
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _deleteCustomDhikr(_activeCustom!),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                ),
                                label: Text(
                                  TranslationService.isArabic
                                      ? 'حذف'
                                      : 'Delete',
                                ),
                              ),
                            ],
                          ),
                        SizedBox(height: isCompact ? 16 : 40),

                        // Active Dhikr Texts
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          constraints: const BoxConstraints(minHeight: 90),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _arabicText,
                                textDirection: TextDirection.rtl,
                                softWrap: true,
                                style: const TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 26,
                                  color: Color(0xFFE5C158),
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _translationText,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.textTheme.bodyMedium?.color
                                      ?.withValues(alpha: 0.6),
                                ),
                                textAlign: TextAlign.center,
                                softWrap: true,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: isCompact ? 16 : 40),

                        // Big Click Area
                        GestureDetector(
                          onTap: _increment,
                          child: ScaleTransition(
                            scale: _scaleAnimation,
                            child: Center(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Progress Circle Ring
                                  SizedBox(
                                    width: 250,
                                    height: 250,
                                    child: CircularProgressIndicator(
                                      value: progressPercent,
                                      strokeWidth: 8,
                                      backgroundColor:
                                          (Theme.of(context)
                                                      .textTheme
                                                      .bodyLarge
                                                      ?.color ??
                                                  Colors.white)
                                              .withValues(alpha: 0.04),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            Color(0xFFE5C158),
                                          ),
                                    ),
                                  ),
                                  // Inner Click Button
                                  Container(
                                    width: 220,
                                    height: 220,
                                    decoration: BoxDecoration(
                                      color: theme.cardColor,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Theme.of(
                                            context,
                                          ).shadowColor.withValues(alpha: 0.2),
                                          blurRadius: 15,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 26,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          // Shrink the count to fit the ring
                                          // instead of letting a long number
                                          // wrap a digit onto its own line.
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              _count.toString(),
                                              maxLines: 1,
                                              softWrap: false,
                                              style: const TextStyle(
                                                fontSize: 64,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              targetReached
                                                  ? (TranslationService
                                                          .isArabic
                                                      ? 'تم بلوغ الهدف $_target'
                                                      : 'Target $_target reached')
                                                  : '${TranslationService.t('target_label')} $_target',
                                              maxLines: 1,
                                              softWrap: false,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: theme
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.color
                                                    ?.withValues(alpha: 0.4),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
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
                                          Colors.white)
                                      .withValues(alpha: 0.24),
                            ),
                            foregroundColor: theme.textTheme.bodyMedium?.color
                                ?.withValues(alpha: 0.7),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                          icon: const Icon(Icons.refresh, size: 18),
                          label: Text(TranslationService.t('reset_count')),
                          onPressed: _reset,
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
