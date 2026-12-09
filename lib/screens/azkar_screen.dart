import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../services/azkar_counters.dart';
import '../services/azkar_data.dart';
import '../services/offline_prayer_service.dart';
import '../models/prayer_models.dart';
import '../services/storage_service.dart';
import '../utils/arabic_reference.dart';
import '../services/azkar_ayah_numbers.dart';
import '../utils/ayah_mark_display.dart';
import '../utils/quran_share_text.dart';
import '../widgets/aya_scripture_text.dart';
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

  /// The counters that belong to a period, and the period the reader is in
  /// now. The after-prayer counter starts again when the next prayer comes in,
  /// which is why the window name is part of its token.
  late final AzkarCounterStore _counterStore;
  String? _prayerWindowName;

  @override
  void initState() {
    super.initState();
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
    _counterStore = AzkarCounterStore(widget.storage);
    _loadPrayerWindow();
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
      _myAzkar = decoded
          .map(
            (e) => AzkarItem(
              id: e['id'] as String,
              arabic: e['arabic'] as String,
              count: e['count'] as int? ?? 1,
              reference: e['reference'] as String? ?? '',
            ),
          )
          .toList();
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
    final data = _myAzkar
        .map(
          (e) => {
            'id': e.id,
            'arabic': e.arabic,
            'count': e.count,
            'reference': e.reference,
          },
        )
        .toList();
    widget.storage.setString('my_azkar_json', jsonEncode(data));
  }

  void _addMyAzkar() {
    final arabicCtrl = TextEditingController();
    final countCtrl = TextEditingController(text: '1');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("أضف ذكر"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: arabicCtrl,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  labelText: "النص العربي",
                  border: const OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: countCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "عدد المرات",
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("إلغاء")),
          ElevatedButton(
            onPressed: () {
              if (arabicCtrl.text.trim().isEmpty) return;
              final id = 'my_${DateTime.now().millisecondsSinceEpoch}';
              setState(() {
                _myAzkar.add(
                  AzkarItem(
                    id: id,
                    arabic: arabicCtrl.text.trim(),
                    count: int.tryParse(countCtrl.text) ?? 1,
                    reference: '',
                  ),
                );
              });
              _saveMyAzkar();
              Navigator.pop(ctx);
            },
            child: Text("إضافة"),
          ),
        ],
      ),
    );
  }

  void _deleteMyAzkar(int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("حذف الذكر"),
        content: Text("هل أنت متأكد من حذف هذا الذكر؟"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("إلغاء")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Aya.danger),
            onPressed: () {
              setState(() {
                _myAzkar.removeAt(index);
              });
              _saveMyAzkar();
              Navigator.pop(ctx);
            },
            child: Text("حذف"),
          ),
        ],
      ),
    );
  }

  void _editMyAzkar(int index) {
    if (index < 0 || index >= _myAzkar.length) return;
    final item = _myAzkar[index];

    final arabicCtrl = TextEditingController(text: item.arabic);
    final countCtrl = TextEditingController(text: item.count.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("تعديل الذكر"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: arabicCtrl,
                maxLines: 3,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  labelText: "نص الذكر",
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: countCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "عدد المرات",
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("إلغاء")),
          ElevatedButton(
            onPressed: () {
              if (arabicCtrl.text.trim().isEmpty) return;
              setState(() {
                _myAzkar[index] = AzkarItem(
                  id: item.id,
                  arabic: arabicCtrl.text.trim(),
                  count: int.tryParse(countCtrl.text) ?? item.count,
                  reference: localizeReference(item.reference),
                );
              });
              _saveMyAzkar();
              Navigator.pop(ctx);
            },
            child: Text("حفظ"),
          ),
        ],
      ),
    );
  }

  void _showMyAzkarOptionsSheet(int index, AzkarItem item) {
    final isAr = true;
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
                title: Text("تعديل الذكر"),
                onTap: () {
                  Navigator.pop(ctx);
                  _editMyAzkar(index);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Aya.danger),
                title: Text("حذف الذكر"),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteMyAzkar(index);
                },
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined, color: Aya.gold),
                title: Text("مشاركة كصورة"),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder: (_) => ShareCardDialog(
                      title: 'ذكر مخصص',
                      categoryOrSource: 'أذكاري',
                      mainText: item.arabic,
                      footnote: '${item.count}x',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Aya.gold),
                title: Text("مشاركة كنص"),
                onTap: () {
                  Navigator.pop(ctx);
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          '${normaliseQuranicMarksForSharing(item.arabic)}\n\n— ${"أذكاري"} • Al Nada App',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined, color: Aya.gold),
                title: Text("نسخ"),
                onTap: () {
                  Navigator.pop(ctx);
                  copyAyahToClipboard(item.arabic);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تم نسخ الذكر'),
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
    final isAr = true;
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
                title: Text("مشاركة كصورة"),
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder: (_) => ShareCardDialog(
                      title: 'ذكر ودعاء',
                      categoryOrSource: item.reference,
                      mainText: item.arabic,
                      footnote: item.freeCount
                          ? item.reference
                          : '${item.count}x • ${item.reference}',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Aya.gold),
                title: Text("مشاركة كنص"),
                onTap: () {
                  Navigator.pop(ctx);
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          '${normaliseQuranicMarksForSharing(item.arabic)}\n\n— ${item.reference} • Al Nada App',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined, color: Aya.gold),
                title: Text("نسخ"),
                onTap: () {
                  Navigator.pop(ctx);
                  copyAyahToClipboard(item.arabic);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تم نسخ الذكر'),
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

  /// The prayer whose window the reader is in, from the times already on the
  /// device. Silence is fine: without a location the after-prayer counter
  /// simply keeps its count until the next tap.
  Future<void> _loadPrayerWindow() async {
    try {
      final lat = widget.storage.getDouble('latitude', defaultValue: 0);
      final lon = widget.storage.getDouble('longitude', defaultValue: 0);
      if (lat == 0 && lon == 0) return;
      final data = await OfflinePrayerService.getPrayerTimes(
        latitude: lat,
        longitude: lon,
        method: widget.storage.getInt('calc_method', defaultValue: 0),
        school: widget.storage.getInt('asr_method', defaultValue: 0),
        customFajr: widget.storage.getDouble(
          'custom_fajr_angle',
          defaultValue: 18.0,
        ),
        customIsha: widget.storage.getDouble(
          'custom_isha_angle',
          defaultValue: 18.0,
        ),
      );
      final name = _prayerNameNow(data, DateTime.now());
      if (mounted && name != null) setState(() => _prayerWindowName = name);
    } catch (_) {}
  }

  static String? _prayerNameNow(PrayerTimeData data, DateTime now) {
    DateTime? at(String value) {
      final parts = value.split(':');
      if (parts.length < 2) return null;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) return null;
      return DateTime(now.year, now.month, now.day, hour, minute);
    }

    final order = <String, DateTime?>{
      'الفجر': at(data.fajr),
      'الظهر': at(data.dhuhr),
      'العصر': at(data.asr),
      'المغرب': at(data.maghrib),
      'العشاء': at(data.isha),
    };
    String? current;
    for (final entry in order.entries) {
      final start = entry.value;
      if (start == null) continue;
      if (!start.isAfter(now)) current = entry.key;
    }
    return current;
  }

  String _counterToken(AzkarCounter counter) => azkarPeriodToken(
    counter.period,
    DateTime.now(),
    prayerName: counter.period == AzkarPeriod.prayer
        ? (_prayerWindowName ?? '')
        : null,
  );

  /// What the card says once the counter is done: the period it was actually
  /// completed in, which the store remembered, never the section on screen.
  Widget _completionLine(AzkarCounter counter, String token, ThemeData theme) {
    final phrase = _counterStore.completion(counter, token);
    if (phrase == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 14, color: _doneInk(theme)),
          const SizedBox(width: 6),
          Text(
            phrase,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _doneInk(theme),
            ),
          ),
        ],
      ),
    );
  }

  /// The width every counter button on this screen uses, from the widest label
  /// the counter can actually show.
  double _counterControlWidth(AzkarCounter counter, ThemeData theme) {
    final style = theme.textTheme.labelLarge;
    final scaler = MediaQuery.textScalerOf(context);
    double widest = 0;
    void measure(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.rtl,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }

    measure('تم');
    for (var n = 0; n <= counter.targets.first; n++) {
      measure('$n متبقي');
    }
    // A single counter carries no sub-counter names, so this list can be
    // empty; only the named ones are measured.
    for (
      var i = 0;
      i < counter.labels.length && i < counter.targets.length;
      i++
    ) {
      measure('${counter.labels[i]} ${counter.targets[i]}');
    }
    // The button's own horizontal padding, plus a pixel for rounding.
    return widest + 21;
  }

  /// The control for a period counter: one button for the daily and the
  /// morning and evening hundreds, three for the after-prayer closing.
  Widget _countedControl(AzkarCounter counter, String token, ThemeData theme) {
    final left = _counterStore.remaining(counter, token);
    final done = _counterStore.isDone(counter, token);
    // The after-prayer counter names the prayer it was finished after, so the
    // line under the card reads as what the reader actually did.
    final completionLabel = counter.period == AzkarPeriod.prayer
        ? 'تمّ بعد صلاة ${_prayerWindowName ?? ''}'.trim()
        : counter.completion;

    // One box for every card. The control used to size itself to its own text,
    // so a card reading «متبقي 4» was wider than the same card reading «تم» or
    // «+1» and the cards' controls did not line up down the list. The wide
    // «متبقي N» form is the reference: every label this counter can show is
    // measured and the widest sets the width, so nothing is cut and no font,
    // count or digit changes.
    final boxWidth = _counterControlWidth(counter, theme);
    Widget button(int index) {
      final isLast = left[index] <= 0;
      final label = counter.targets.length > 1
          ? '${counter.labels[index]} ${left[index]}'
          : (isLast ? 'تم' : '${left[index]} متبقي');
      return ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isLast ? Aya.goldMid : Aya.gold,
          foregroundColor: isLast
              ? theme.textTheme.bodyLarge?.color
              : Aya.ground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: Size(boxWidth, 30),
          maximumSize: Size(boxWidth, 30),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: done
            ? null
            : () {
                setState(() {
                  _counterStore.tap(
                    counter,
                    token,
                    index,
                    completion: completionLabel,
                  );
                });
                HapticFeedback.selectionClick();
                if (_counterStore.isDone(counter, token)) {
                  HapticFeedback.vibrate();
                }
              },
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      );
    }

    if (counter.targets.length == 1) return button(0);
    // Three buttons and the chip share one row, so they wrap rather than run
    // off the card on a narrow phone.
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 4,
      runSpacing: 4,
      children: [for (var i = 0; i < counter.targets.length; i++) button(i)],
    );
  }

  /// One card can carry more than one surah in a single string; the mu'awwidhat
  /// does. Nothing in the text changes here: it is cut at each basmala, so the
  /// three read as three runs instead of one block.
  static const String _basmalaStripped = 'بسم الله الرحمن الرحيم';

  static List<String> splitScriptureRuns(String text) {
    final marks = RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06ED\u0640]');
    final chars = <String>[];
    final origin = <int>[];
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (marks.hasMatch(ch)) continue;
      chars.add(ch == '\u0671' ? 'ا' : ch);
      origin.add(i);
    }
    final stripped = chars.join();
    final starts = <int>[];
    var from = 0;
    while (true) {
      final found = stripped.indexOf(_basmalaStripped, from);
      if (found < 0) break;
      starts.add(origin[found]);
      from = found + 1;
    }
    if (starts.length < 2) return <String>[text];
    final runs = <String>[];
    for (var i = 0; i < starts.length; i++) {
      final end = i + 1 < starts.length ? starts[i + 1] : text.length;
      runs.add(text.substring(starts[i], end).trim());
    }
    return runs;
  }

  Widget _scriptureBody(String text, ThemeData theme, {List<int?>? numbers}) {
    final runs = splitScriptureRuns(text);
    const style = TextStyle(
      fontSize: 22,
      height: 1.8,
      fontWeight: FontWeight.bold,
    );
    if (runs.length < 2) {
      return AyaScriptureText(text: text, style: style, numbers: numbers);
    }
    final children = <Widget>[];
    for (var i = 0; i < runs.length; i++) {
      if (i > 0) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Aya.gold.withValues(alpha: 0.35)),
          ),
        );
      }
      children.add(
        AyaScriptureText(text: runs[i], style: style, numbers: numbers),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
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
        final counterId = azkarCounterForItem[item.id];
        if (counterId != null) {
          final counter = azkarCounters[counterId]!;
          _counterStore.reset(counter, _counterToken(counter));
        }
      }
    });
    _saveCounts();
    HapticFeedback.mediumImpact();
  }

  /// What the tab says, counted the way the cards are read: a period counter
  /// is done when its own period says so, and a card that carries no counter,
  /// a merit statement or a free count, is not work the reader owes, so it is
  /// not in the denominator either.
  String _getTabProgress(List<AzkarItem> items) {
    var completed = 0;
    var total = 0;
    for (final item in items) {
      final counterId = azkarCounterForItem[item.id];
      if (counterId != null) {
        final counter = azkarCounters[counterId]!;
        total++;
        if (_counterStore.isDone(counter, _counterToken(counter))) completed++;
        continue;
      }
      if (item.freeCount || azkarMeritItems.contains(item.id)) continue;
      if (azkarQuietCountItems.contains(item.id)) continue;
      // The target comes from the note, as the pill and the button do. A card
      // whose note states no number asks for no target, so it can never be
      // finished and it stays out of the denominator.
      final stated = azkarNoteCount(item.howMany);
      if (stated == null) continue;
      total++;
      if ((_countsCache[item.id] ?? stated) == 0) completed++;
    }
    return "$completed/$total";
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
                const Icon(Icons.add_circle, size: 14, color: Aya.gold),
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
            // Category Tabs. The first row on the screen: the SafeArea above
            // takes the notch, so nothing here draws under the clock.
            Container(
              key: const Key('azkar-toolbar'),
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
                    label: 'الصباح',
                    badge: _getTabProgress(AzkarData.morning),
                  ),
                  _azkarTab(
                    index: 1,
                    label: 'المساء',
                    badge: _getTabProgress(AzkarData.evening),
                  ),
                  _azkarTab(
                    index: 2,
                    label: 'بعد الصلاة',
                    badge: _getTabProgress(AzkarData.postPrayer),
                  ),
                  _azkarTab(
                    index: 3,
                    label: "الصلاة",
                    badge: _getTabProgress(AzkarData.salahSpecific),
                  ),
                  _azkarTab(
                    index: 4,
                    label: 'أدعية يومية',
                    badge: _getTabProgress(AzkarData.daily),
                  ),
                  _azkarTab(
                    index: 5,
                    label: "النوم والاستيقاظ",
                    badge: _getTabProgress(AzkarData.sleepWaking),
                  ),
                  // No count on this tab. How many names a list holds is a
                  // claim of its own, and this page does not make it.
                  _azkarTab(index: 6, label: "أسماء الله"),
                  _azkarTab(
                    index: 7,
                    label: "التوبة والاستغفار",
                    badge: _getTabProgress(AzkarData.forgivenessTawbah),
                  ),
                  _azkarTab(
                    index: 8,
                    label: "الهم والكرب",
                    badge: _getTabProgress(AzkarData.calamityDistress),
                  ),
                  _azkarTab(
                    index: 9,
                    label: "الرقية والحفظ",
                    badge: _getTabProgress(AzkarData.protectionRuqyah),
                  ),
                  _azkarTab(
                    index: 10,
                    label: "المرض والعيادة",
                    badge: _getTabProgress(AzkarData.illnessVisiting),
                  ),
                  _azkarTab(
                    index: 11,
                    label: "المطر والاستسقاء",
                    badge: _getTabProgress(AzkarData.rainIstisqa),
                  ),
                  _azkarTab(
                    index: 12,
                    label: "الدعاء للمتوفين",
                    badge: '${AzkarData.parentsDuas.length}',
                  ),
                  _azkarTab(
                    index: 13,
                    label: "المقابر",
                    badge: '${AzkarData.maqabir.length}',
                  ),
                  _azkarTab(
                    index: 14,
                    label: "أدعية رمضان",
                    badge: '${AzkarData.ramadanDuas.length}',
                  ),
                  _azkarTab(
                    index: 15,
                    label: "أذكاري",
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
                  MaterialPageRoute(builder: (_) => const SalahGuideScreen()),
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
                "وضع الصلاة: خطوة بخطوة",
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
    final isAr = true;
    final parts = <String>[];
    if (item.when.isNotEmpty) {
      parts.add('${'يُقال'}: ${item.when}');
    }
    if (item.howMany.isNotEmpty) {
      parts.add('${'المطلوب'}: ${item.howMany}');
    }
    if (item.occasion.isNotEmpty) {
      parts.add('${'المناسبة'}: ${item.occasion}');
    }
    if (parts.isEmpty && item.noteLine.isEmpty) {
      return const SizedBox.shrink();
    }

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (parts.isNotEmpty)
                  Text(
                    parts.join(' · '),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.6,
                      fontWeight: FontWeight.w500,
                      color: accent,
                    ),
                  ),
                if (item.noteLine.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: parts.isEmpty ? 0 : 4),
                    child: Text(
                      item.noteLine,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.6,
                        fontWeight: FontWeight.w400,
                        color: accent.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A counter with no target: tap anywhere on the card to add one, and a
  /// reset control above it. The number is scaled down so 100000 still fits.
  Widget _freeCounter(AzkarItem item, int current) {
    final isAr = true;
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
                  'تصفير',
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
          label: 'أضف ذكرًا',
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

  /// The count pill on a card. A card with no note prints no count at all,
  /// so nothing on screen reads as a claim about the source when there is
  /// only the absence of a note.
  String? _countChipLabel(AzkarItem item, AzkarCounter? counter) {
    if (item.freeCount) {
      return item.howMany.isEmpty ? null : item.howMany;
    }
    if (azkarQuietCountItems.contains(item.id)) return null;
    if (counter != null && counter.targets.length > 1) {
      return counter.targets.join(' + ');
    }
    if (counter != null) {
      return 'المطلوب ${counter.targets.first}';
    }
    final stated = azkarNoteCount(item.howMany);
    if (stated == null) return null;
    return 'المطلوب $stated';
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
                icon: const Icon(Icons.restore, size: 16, color: Aya.gold),
                label: Text(
                  'تصفير',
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
              final counterId = azkarCounterForItem[item.id];
              final counter = counterId == null
                  ? null
                  : azkarCounters[counterId];
              final token = counter == null ? '' : _counterToken(counter);
              // The number a card asks for comes from its note. A note that
              // states none leaves the card with a plain tap counter and no
              // target, so nothing on screen claims a count the source does
              // not.
              final quiet = azkarQuietCountItems.contains(item.id);
              final stated = counter == null && !quiet
                  ? azkarNoteCount(item.howMany)
                  : null;
              final hasTarget = counter != null || stated != null;
              final startCount = item.freeCount
                  ? 0
                  : (stated ?? (quiet ? 0 : item.startCount));
              final currentCount = _countsCache[item.id] ?? startCount;
              // A free counter has no target, so it is never "done". A period
              // counter is done when every sub-counter is, and that answer
              // belongs to the counter's own period.
              final isDone = counter != null
                  ? _counterStore.isDone(counter, token)
                  : (stated != null && currentCount == 0);

              return GestureDetector(
                onLongPress: () => _showAzkarOptionsSheet(item),
                // A free counter counts from anywhere on the card. The
                // reset chip keeps its own detector and wins the arena,
                // so a reset never double-counts.
                onTap: item.freeCount || (!hasTarget && !quiet)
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
                        // Card Top Row. The tap chip sits on the right, where
                        // the thumb reaches it; the count it is counting sits
                        // on the left.
                        Row(
                          textDirection: TextDirection.rtl,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Free counter: only goes up, no target, zeroed
                            // from its own control above it.
                            if (item.freeCount)
                              _freeCounter(item, currentCount)
                            else if (counter != null)
                              Flexible(
                                child: _countedControl(counter, token, theme),
                              )
                            // A card whose note states no number, and a card
                            // ruled to carry no counter, get no target: the
                            // first a plain tap counter, the second nothing.
                            else if (quiet)
                              const SizedBox.shrink()
                            else if (stated == null)
                              _freeCounter(item, currentCount)
                            // Interactive decrement counter
                            else
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDone
                                      ? Aya.goldMid
                                      : Aya.gold,
                                  foregroundColor: isDone
                                      ? Theme.of(
                                          context,
                                        ).textTheme.bodyLarge?.color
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
                                  isDone ? 'تم' : "$currentCount ${'متبقي'}",
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onPressed: isDone
                                    ? null
                                    : () => _decrementCount(item.id, stated),
                              ),
                            if (_countChipLabel(item, counter) != null)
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
                                      _countChipLabel(item, counter)!,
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
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Arabic text (Right Aligned)
                        Align(
                          alignment: Alignment.centerRight,
                          child: _scriptureBody(
                            item.arabic,
                            theme,
                            numbers: kAzkarAyahNumbers[item.id],
                          ),
                        ),
                        _buildExplainLine(item, theme),
                        const SizedBox(height: 16),
                        // Reference citation
                        Text(
                          "${'المصدر'}: ${localizeReference(item.reference)}",
                          style: TextStyle(
                            fontSize: 10,
                            color: theme.textTheme.bodyMedium?.color
                                ?.withValues(alpha: 0.4),
                          ),
                        ),
                        if (counter != null)
                          _completionLine(counter, token, theme),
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
                  'تصفير',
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
                  AyaScriptureText(
                    text: item.arabic,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Aya.gold,
                    ),
                  ),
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
                  icon: const Icon(
                    Icons.delete_sweep,
                    size: 16,
                    color: Aya.danger,
                  ),
                  label: Text(
                    "مسح الكل",
                    style: const TextStyle(
                      color: Aya.danger,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
              TextButton.icon(
                onPressed: _addMyAzkar,
                icon: const Icon(Icons.add_circle, size: 16, color: Aya.gold),
                label: Text(
                  "أضف ذكر",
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
        if (_myAzkar.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bookmark_add_outlined,
                    size: 64,
                    color: Aya.textSecondary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "لا يوجد أذكار مخصصة",
                    style: TextStyle(fontSize: 16, color: Aya.textTertiary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "اضغط على '+' لإضافة ذكرك الخاص",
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
                          // Card Top Row. The tap chip sits on the right,
                          // where the thumb reaches it.
                          Row(
                            textDirection: TextDirection.rtl,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Interactive decrement counter
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDone
                                      ? Aya.goldMid
                                      : Aya.gold,
                                  foregroundColor: isDone
                                      ? Theme.of(
                                          context,
                                        ).textTheme.bodyLarge?.color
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
                                  isDone ? 'تم' : "$currentCount ${'متبقي'}",
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onPressed: isDone
                                    ? null
                                    : () =>
                                          _decrementCount(item.id, item.count),
                              ),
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
                                  "المطلوب ${item.count}",
                                  style: const TextStyle(
                                    color: Aya.gold,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Arabic text (Right Aligned)
                          Align(
                            alignment: Alignment.centerRight,
                            child: AyaScriptureText(
                              text: item.arabic,
                              numbers: kAzkarAyahNumbers[item.id],
                              style: const TextStyle(
                                fontSize: 22,
                                height: 1.8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Source Citation
                          Text(
                            "${'المصدر'}: ${item.reference.isNotEmpty ? localizeReference(item.reference) : ('أذكار مخصصة')}",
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
