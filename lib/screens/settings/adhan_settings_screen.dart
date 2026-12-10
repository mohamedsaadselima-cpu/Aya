import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/storage_service.dart';
import '../../services/adhan_audio_service.dart';
import '../../services/alarm_health_service.dart';
import '../../services/notification_service.dart';
import '../../services/offline_prayer_service.dart';
import '../../services/api_service.dart';
import '../../models/prayer_models.dart';
import '../../core/adhan_native_controller.dart';
import '../../theme/aya_design.dart';

class AdhanSettingsScreen extends StatefulWidget {
  const AdhanSettingsScreen({super.key});

  @override
  State<AdhanSettingsScreen> createState() => _AdhanSettingsScreenState();
}

class _AdhanSettingsScreenState extends State<AdhanSettingsScreen> {
  StorageService? _storage;
  bool _loading = true;

  /// Why the screen could not open its data, when it could not.
  ///
  /// This screen used to clear [_loading] at the end of one happy path and
  /// nowhere else, so anything that threw while it was loading, or a native
  /// call that never answered, left it on the spinner forever with nothing
  /// said. A failure now ends the spinner and says what failed.
  String? _loadError;
  String? _previewingReciter;
  String? _previewingTone;
  Timer? _debounceRescheduleTimer;

  Map<String, dynamic> _healthStatus = {};

  final List<String> _prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  final Map<String, String> _prayerNamesAr = {
    'fajr': 'الفجر',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  final Map<String, String> _prayerNamesEn = {
    'fajr': 'Fajr',
    'dhuhr': 'Dhuhr',
    'asr': 'Asr',
    'maghrib': 'Maghrib',
    'isha': 'Isha',
  };

  final Map<String, String> _standardRecitersAr = {
    'mishary': 'مشاري العفاسي (الكويت)',
    'abdul_basit': 'عبد الباسط عبد الصمد (مصر)',
    'manssour': 'منصور الزهراني (السعودية)',
    'maghriby': 'نور الدين الهذيوي (القدس)',
    'kazabri': 'عمر القزابري (المغرب)',
    'riad': 'رياض الجزائري (الجزائر)',
    'nakshabandi': 'سيد النقشبندي (مصر)',
  };

  final Map<String, String> _standardRecitersEn = {
    'mishary': 'Mishary Al-Afasy (Kuwait)',
    'abdul_basit': 'Abdul Basit (Egypt)',
    'manssour': 'Manssour Al-Zahrani (Saudi Arabia)',
    'maghriby': 'Nurdin Al-Maghriby (Al-Quds)',
    'kazabri': 'Omar Al-Kazabri (Morocco)',
    'riad': 'Riad Al-Djazairi (Algeria)',
    'nakshabandi': 'Sayed Al-Nakshabandi (Egypt)',
  };

  final Map<String, String> _fajrRecitersAr = {
    'mishary': 'مشاري العفاسي - الفجر (الكويت)',
    'abdul_basit': 'عبد الباسط عبد الصمد - الفجر (مصر)',
    'manssour': 'منصور الزهراني - الفجر (السعودية)',
    'madinah': 'أذان المسجد النبوي (المدينة المنورة)',
    'nurdin': 'نور الدين الهذيوي - الفجر (المغرب)',
  };

  final Map<String, String> _fajrRecitersEn = {
    'mishary': 'Mishary Al-Afasy - Fajr (Kuwait)',
    'abdul_basit': 'Abdul Basit - Fajr (Egypt)',
    'manssour': 'Manssour Al-Zahrani - Fajr (Saudi Arabia)',
    'madinah': 'Madinah Prophet\'s Mosque Adhan',
    'nurdin': 'Nurdin Al-Haddiwi - Fajr (Morocco)',
  };

  @override
  void initState() {
    super.initState();
    _initStorage();
  }

  Future<void> _initStorage() async {
    try {
      _storage = await StorageService.getInstance();
      await _loadHealthStatus();
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = null;
        });
      }
    } catch (e) {
      debugPrint('adhan settings: could not load: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = e.toString();
        });
      }
    }
  }

  Future<void> _loadHealthStatus() async {
    try {
      final health = await AlarmHealthService.checkHealth();
      if (mounted) {
        setState(() {
          _healthStatus = health;
        });
      }
    } catch (e) {
      // A health read that fails is not a reason to lose the settings: the
      // alarms are read-only here. Say so on the card and let the rest render.
      debugPrint('adhan settings: health check failed: $e');
      if (mounted) {
        setState(() {
          _healthStatus = {'unavailable': true};
        });
      }
    }
  }

  @override
  void dispose() {
    _debounceRescheduleTimer?.cancel();
    AdhanAudioService.instance.stopPreview();
    super.dispose();
  }

  Future<void> _toggleTonePreview(String tone) async {
    if (_previewingTone == tone) {
      await AdhanAudioService.instance.stopPreview();
      if (mounted) {
        setState(() {
          _previewingTone = null;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _previewingReciter = null;
        _previewingTone = tone;
      });
    }
    try {
      await AdhanAudioService.instance.playNotificationTonePreview(
        tone,
        onComplete: () {
          if (mounted && _previewingTone == tone) {
            setState(() {
              _previewingTone = null;
            });
          }
        },
      );
      if (tone == 'system' && mounted) {
        setState(() {
          _previewingTone = null;
        });
      }
    } catch (e) {
      debugPrint('Error playing tone preview: $e');
      if (mounted && _previewingTone == tone) {
        setState(() {
          _previewingTone = null;
        });
      }
    }
  }

  Future<void> _changeNotificationSoundTone(String val) async {
    await _storage?.setString('notification_sound_tone', val);
    setState(() {});
    _debouncedReschedule();
  }

  Future<void> _togglePreview(String reciterKey, bool isFajr) async {
    if (_previewingReciter == reciterKey) {
      await AdhanAudioService.instance.stopPreview();
      if (mounted) {
        setState(() {
          _previewingReciter = null;
        });
      }
      return;
    }

    setState(() {
      _previewingTone = null;
      _previewingReciter = reciterKey;
    });

    try {
      await AdhanAudioService.instance.playPreview(
        reciterKey,
        isFajr: isFajr,
        onComplete: () {
          if (mounted && _previewingReciter == reciterKey) {
            setState(() {
              _previewingReciter = null;
            });
          }
        },
      );
    } catch (e) {
      debugPrint('Error playing preview: $e');
      if (mounted && _previewingReciter == reciterKey) {
        setState(() {
          _previewingReciter = null;
        });
      }
    }
  }

  void _debouncedReschedule() {
    _debounceRescheduleTimer?.cancel();
    _debounceRescheduleTimer = Timer(const Duration(milliseconds: 600), () {
      _rescheduleAlarms();
    });
  }

  Future<void> _rescheduleAlarms() async {
    if (_storage == null) return;
    try {
      final loc = _storage!.getLocation();
      final method = _storage!.getInt('calc_method', defaultValue: 0);
      final school = _storage!.getInt('asr_method', defaultValue: 0);

      PrayerTimeData data;
      try {
        data = await ApiService.fetchPrayerTimes(
          latitude: loc['latitude'] ?? 30.0444,
          longitude: loc['longitude'] ?? 31.2357,
          method: method,
          school: school,
        );
      } catch (_) {
        data = await OfflinePrayerService.getPrayerTimes(
          latitude: loc['latitude'] ?? 30.0444,
          longitude: loc['longitude'] ?? 31.2357,
          method: method,
          school: school,
        );
      }
      await NotificationService().schedulePrayerAlarms(data, _storage!);
      await _loadHealthStatus();
    } catch (_) {}
  }

  Future<void> _setAllAdhansMode(String mode) async {
    await _storage?.setString('adhan_alert_mode', mode);
    for (final p in _prayers) {
      await _storage?.setString('adhan_mode_$p', mode);
    }
    setState(() {});
    _debouncedReschedule();
  }

  Future<void> _setAllPreAdhansMode(String mode) async {
    await _storage?.setString('pre_adhan_alert_mode', mode);
    for (final p in _prayers) {
      await _storage?.setString('pre_adhan_${p}_mode', mode);
    }
    setState(() {});
    _debouncedReschedule();
  }

  String _getAllAdhansCurrentMode() {
    final modes = _prayers
        .map(
          (p) =>
              _storage?.getString(
                'adhan_mode_$p',
                defaultValue: 'real_reciter',
              ) ??
              'real_reciter',
        )
        .toSet();
    if (modes.length == 1) {
      return modes.first;
    }
    return 'custom';
  }

  String _getAllPreAdhansCurrentMode() {
    final modes = _prayers
        .map(
          (p) =>
              _storage?.getString(
                'pre_adhan_${p}_mode',
                defaultValue: 'vibrate',
              ) ??
              'vibrate',
        )
        .toSet();
    if (modes.length == 1) {
      return modes.first;
    }
    return 'custom';
  }

  Future<void> _applyRemindersToAll() async {
    for (final p in _prayers) {
      await _storage?.setBool('pre_adhan_${p}_early_enabled', true);
      await _storage?.setInt(
        'pre_adhan_${p}_early_minutes',
        p == 'fajr' ? 45 : 30,
      );
      await _storage?.setBool('pre_adhan_${p}_iqamah_enabled', true);
      await _storage?.setInt(
        'pre_adhan_${p}_iqamah_minutes',
        p == 'maghrib' ? 10 : (p == 'fajr' ? 25 : 15),
      );
    }
    setState(() {});
    _debouncedReschedule();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تفعيل التنبيهات المتعددة (مبكر + إقامة) لجميع الصلوات!',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _applyGlobalReciter(String reciter) async {
    await _storage?.setString('adhan_reciter', reciter);
    for (final p in _prayers) {
      if (p != 'fajr') {
        await _storage?.setString('adhan_reciter_$p', reciter);
      }
    }
    setState(() {});
    _debouncedReschedule();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تطبيق المؤذن على جميع الصلوات!'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = true;
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: Text('تخصيص الأذان والتنبيهات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _buildLoadFailure(theme)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Explanation box
                  _buildExplanationCard(theme),
                  const SizedBox(height: 20),

                  // 2. Alarm health
                  _buildGroupHeader('حالة المنبهات', primaryColor),
                  const SizedBox(height: 10),
                  _buildHealthCard(isAr, primaryColor, theme),
                  const SizedBox(height: 20),

                  // 3. Quick test
                  _buildGroupHeader('تجربة سريعة', primaryColor),
                  const SizedBox(height: 10),
                  _buildTestCard(isAr, primaryColor, theme),
                  const SizedBox(height: 20),

                  // 4. Quick batch presets for the five prayers
                  _buildGroupHeader('تعيين سريع للصلوات الخمس', primaryColor),
                  const SizedBox(height: 10),
                  _buildQuickBatchCard(isAr, primaryColor, theme),
                  const SizedBox(height: 20),

                  // 5. Per-prayer settings
                  _buildGroupHeader('كل صلاة لوحدها', primaryColor),
                  const SizedBox(height: 10),

                  ..._prayers.map(
                    (prayer) =>
                        _buildPrayerCard(prayer, isAr, primaryColor, theme),
                  ),

                  const SizedBox(height: 24),

                  // 6. Global options
                  _buildGroupHeader('إعدادات عامة', primaryColor),
                  const SizedBox(height: 10),

                  _buildGlobalOptions(isAr, primaryColor, theme),
                ],
              ),
            ),
    );
  }

  Widget _buildGroupHeader(String title, Color primaryColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
    );
  }

  Widget _buildExplanationCard(ThemeData theme) {
    final bodyStyle = TextStyle(
      fontSize: 13,
      height: 1.6,
      color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
    );
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Aya.hairline),
      ),
      color: Aya.cardFill,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'إيه الفرق بين التلاتة؟',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Aya.gold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '1. الأذان: الصوت الكامل وقت الصلاة.\n'
              '2. التنبيه المسبق: نغمة صغيرة قبل الأذان بدقايق، تفتح بيها عينك.\n'
              '3. نغمة التنبيهات: الصوت اللي بيطلع مع الإشعار نفسه.',
              style: bodyStyle,
            ),
            const SizedBox(height: 12),
            Text(
              'كل صلاة ليها إعدادتها لوحدها. «تعيين سريع» بيظبط الخمسة مرة واحدة، وبعد كده تقدر تعدّل أي صلاة لوحدها من تحت.',
              style: bodyStyle,
            ),
            const SizedBox(height: 12),
            Text(
              'وزرار «تجربة» بيشغّل نفس اللي هيحصل بالظبط بعد ٥ ثواني، مش حاجة تانية.',
              style: bodyStyle,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickBatchCard(bool isAr, Color primaryColor, ThemeData theme) {
    final allAdhansMode = _getAllAdhansCurrentMode();
    final allPreMode = _getAllPreAdhansCurrentMode();
    final currentSoundTone =
        _storage?.getString('notification_sound_tone', defaultValue: 'cut1') ??
        'cut1';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: primaryColor.withValues(alpha: 0.2)),
      ),
      color: primaryColor.withValues(alpha: 0.05),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bolt, color: primaryColor, size: 22),
                const SizedBox(width: 8),
                Text(
                  'ضبط الأذان والتنبيه المسبق',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'تعيين النمط للصلوات الخمس (صوت، اهتزاز فقط، أو تخصيص يدوي)',
              style: TextStyle(
                fontSize: 12,
                color: theme.textTheme.bodyMedium?.color?.withValues(
                  alpha: 0.7,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Adhan Preset Selector
            Row(
              children: [
                Expanded(
                  child: Text(
                    'نمط الأذان:',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: allAdhansMode,
                      items: [
                        DropdownMenuItem(
                          value: 'real_reciter',
                          child: Text('صوت المؤذن'),
                        ),
                        DropdownMenuItem(
                          value: 'vibrate',
                          child: Text('اهتزاز فقط'),
                        ),
                        DropdownMenuItem(
                          value: 'off',
                          child: Text('مغلق / صامت'),
                        ),
                        if (allAdhansMode == 'custom')
                          DropdownMenuItem(
                            value: 'custom',
                            child: Text('تخصيص يدوي'),
                          ),
                      ],
                      onChanged: (val) {
                        if (val != null && val != 'custom') {
                          _setAllAdhansMode(val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Pre-Adhan Preset Selector
            Row(
              children: [
                Expanded(
                  child: Text(
                    'التنبيه المسبق:',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: allPreMode,
                      items: [
                        DropdownMenuItem(
                          value: 'sound',
                          child: Text('نغمة تنبيه'),
                        ),
                        DropdownMenuItem(
                          value: 'vibrate',
                          child: Text('اهتزاز فقط'),
                        ),
                        DropdownMenuItem(value: 'off', child: Text('مغلق')),
                        if (allPreMode == 'custom')
                          DropdownMenuItem(
                            value: 'custom',
                            child: Text('تخصيص يدوي'),
                          ),
                      ],
                      onChanged: (val) {
                        if (val != null && val != 'custom') {
                          _setAllPreAdhansMode(val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Notification Tone / Pre-Adhan Audio Selector
            Row(
              children: [
                Expanded(
                  child: Text(
                    'نغمة التنبيهات:',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (currentSoundTone != 'system') ...[
                  IconButton(
                    iconSize: 22,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    icon: Icon(
                      _previewingTone == currentSoundTone
                          ? Icons.stop_circle_rounded
                          : Icons.play_circle_fill_rounded,
                      color: primaryColor,
                    ),
                    tooltip: 'استماع',
                    onPressed: () => _toggleTonePreview(currentSoundTone),
                  ),
                  const SizedBox(width: 4),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value:
                          [
                            'cut1',
                            'chime',
                            'call',
                            'takbeer',
                            'salati',
                            'system',
                          ].contains(currentSoundTone)
                          ? currentSoundTone
                          : 'cut1',
                      items: [
                        DropdownMenuItem(
                          value: 'cut1',
                          child: Text(
                            'مقطع من الأذان',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'chime',
                          child: Text(
                            'نغمة هادئة',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'call',
                          child: Text(
                            'نداء الأذان',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'takbeer',
                          child: Text(
                            'تكبيرات',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'salati',
                          child: Text(
                            'إلا صلاتي (العفاسي)',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'system',
                          child: Text(
                            'نغمة النظام',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _changeNotificationSoundTone(val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Global Reciter Row
            Row(
              children: [
                Expanded(
                  child: Text(
                    'المؤذن الموحد للصلوات:',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value:
                          _standardRecitersEn.containsKey(
                            _storage?.getString(
                              'adhan_reciter',
                              defaultValue: 'mishary',
                            ),
                          )
                          ? _storage?.getString(
                              'adhan_reciter',
                              defaultValue: 'mishary',
                            )
                          : 'mishary',
                      items: (_standardRecitersAr).entries.map((e) {
                        return DropdownMenuItem<String>(
                          value: e.key,
                          child: Text(
                            e.value,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          _applyGlobalReciter(val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Batch apply multi-reminders button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: BorderSide(color: primaryColor.withValues(alpha: 0.35)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
                icon: Icon(Icons.more_time_rounded, size: 18),
                label: Text(
                  'تفعيل التنبيهات المتعددة لجميع الصلوات',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: _applyRemindersToAll,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What the reader sees when the screen cannot open its own data, instead of
  /// a spinner that never ends.
  Widget _buildLoadFailure(ThemeData theme) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: Aya.danger,
              size: 44,
            ),
            const SizedBox(height: 14),
            const Text(
              'تعذر فتح إعدادات الأذان',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'الإعدادات المحفوظة ما اتغيرتش. جرّب تفتحها تاني.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: theme.textTheme.bodyMedium?.color?.withValues(
                  alpha: 0.75,
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              key: ValueKey('adhan_settings_retry'),
              onPressed: () {
                setState(() {
                  _loading = true;
                  _loadError = null;
                });
                _initStorage();
              },
              child: Text('إعادة المحاولة'),
            ),
            const SizedBox(height: 10),
            SelectableText(
              _loadError ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: theme.textTheme.bodyMedium?.color?.withValues(
                  alpha: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthCard(bool isAr, Color primaryColor, ThemeData theme) {
    // The health read failed. Saying "0 scheduled" would be a false statement
    // about the reader's alarms, so this says what is true instead: unknown.
    if (_healthStatus['unavailable'] == true) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Aya.hairline),
        ),
        color: Aya.cardFill.withValues(alpha: 0.08),
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(
                Icons.help_outline_rounded,
                color: Aya.textSecondary,
                size: 30,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تعذر قراءة حالة التنبيهات',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'الإعدادات تحت شغلك زي ما هي، والمشكلة في قراءة الحالة بس.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.textTheme.bodyMedium?.color?.withValues(
                          alpha: 0.75,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final bool isHealthy = _healthStatus['isHealthy'] as bool? ?? false;
    final int active = _healthStatus['active'] as int? ?? 0;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isHealthy
              ? Aya.cardFill.withValues(alpha: 0.3)
              : Aya.danger.withValues(alpha: 0.3),
        ),
      ),
      color: isHealthy
          ? Aya.cardFill.withValues(alpha: 0.08)
          : Aya.danger.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(
              isHealthy
                  ? Icons.check_circle_rounded
                  : Icons.warning_amber_rounded,
              color: isHealthy ? Aya.gold : Aya.danger,
              size: 30,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isHealthy
                        ? ('منبهات الأذان نشطة وفعالة')
                        : ('تحذير حالة التنبيهات'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: isHealthy ? Aya.gold : Aya.danger,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'عدد التنبيهات المجدولة حالياً: $active',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isHealthy
                          ? (theme.brightness == Brightness.dark
                                ? Aya.gold
                                : Aya.gold)
                          : (theme.brightness == Brightness.dark
                                ? Aya.danger
                                : Aya.danger),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'تحديث',
              onPressed: () async {
                await _loadHealthStatus();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestCard(bool isAr, Color primaryColor, ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.science_outlined, color: primaryColor, size: 22),
                const SizedBox(width: 10),
                Text(
                  'تجربة المنبهات والتنبيهات المباشرة',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'جدولة منبه تجريبي يعمل بعد ٥ ثوانٍ لاختبار صوت الأذان والتنبيه المسبق',
              style: TextStyle(
                fontSize: 12.5,
                color: theme.textTheme.bodyMedium?.color?.withValues(
                  alpha: 0.7,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.notifications_active, size: 18),
                    label: Text(
                      'تجربة الأذان (٥ث)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: theme.colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      final testTime = DateTime.now().add(
                        const Duration(seconds: 5),
                      );
                      final selectedReciter =
                          AdhanAudioService.resolveReciterId(
                            isFajr: false,
                            customReciter: _storage?.getString(
                              'adhan_reciter_dhuhr',
                            ),
                            defaultReciter: _storage?.getString(
                              'adhan_reciter',
                              defaultValue: 'mishary',
                            ),
                          );
                      final rawName =
                          AdhanAudioService.standardReciterUrls[selectedReciter]
                              ?.replaceAll('.mp3', '') ??
                          'adhan_meshary_al_fasy_kuwait';
                      await AdhanNativeController.instance.schedulePrayerAlarm(
                        id: 9999,
                        time: testTime,
                        mp3ResName: rawName,
                        prayerName: 'الظهر',
                        soundTest: true,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تمت جدولة الأذان التجريبي! سيعمل خلال ٥ ثوانٍ...',
                            ),
                            duration: const Duration(seconds: 4),
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.alarm_on, size: 18),
                    label: Text(
                      'تنبيه مسبق (٥ث)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      final testTime = DateTime.now().add(
                        const Duration(seconds: 5),
                      );
                      await AdhanNativeController.instance
                          .schedulePreAdhanAlarm(
                            id: 9998,
                            time: testTime,
                            prayerName: 'الظهر',
                            minutesBefore: 15,
                            alertMode: 'sound',
                          );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تمت جدولة التنبيه المسبق التجريبي! سيعمل خلال ٥ ثوانٍ...',
                            ),
                            duration: const Duration(seconds: 4),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: Aya.goldMid,
                ),
                label: Text(
                  'تجربة تنبيه قرب انتهاء الوقت (٥ث)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final testTime = DateTime.now().add(
                    const Duration(seconds: 5),
                  );
                  await AdhanNativeController.instance.schedulePreAdhanAlarm(
                    id: 9997,
                    time: testTime,
                    prayerName: '⚠️ ينتهي وقت صلاة الظهر قريباً',
                    minutesBefore: 15,
                    alertMode: 'sound',
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تمت جدولة تنبيه قرب انتهاء الوقت التجريبي! سيعمل خلال ٥ ثوانٍ...',
                        ),
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrayerCard(
    String prayer,
    bool isAr,
    Color primaryColor,
    ThemeData theme,
  ) {
    final prayerName = _prayerNamesAr[prayer]!;
    final String modeKey = 'adhan_mode_$prayer';
    final String offsetKey = 'pre_adhan_${prayer}_minutes';
    final String preModeKey = 'pre_adhan_${prayer}_mode';
    final String reciterKeyName = prayer == 'fajr'
        ? 'fajr_adhan_reciter'
        : 'adhan_reciter_$prayer';

    final currentMode =
        _storage?.getString(modeKey, defaultValue: 'real_reciter') ??
        'real_reciter';
    final currentOffset =
        _storage?.getInt(
          offsetKey,
          defaultValue: prayer == 'fajr' ? 20 : (prayer == 'maghrib' ? 10 : 15),
        ) ??
        15;
    final currentPreMode =
        _storage?.getString(preModeKey, defaultValue: 'vibrate') ?? 'vibrate';
    // The reader's own on/off for this prayer's pre-adhan alert. On unless they
    // turn it off: the alert shipped before this switch existed, so no prayer
    // starts silenced by the upgrade.
    final bool preAdhanEnabled =
        _storage?.getBool('pre_adhan_${prayer}_enabled', defaultValue: true) ??
        true;
    final currentReciter = AdhanAudioService.resolveReciterId(
      isFajr: prayer == 'fajr',
      customReciter: _storage?.getString(reciterKeyName),
      defaultReciter: _storage?.getString(
        'adhan_reciter',
        defaultValue: 'mishary',
      ),
    );

    final bool earlyEnabled =
        _storage?.getBool(
          'pre_adhan_${prayer}_early_enabled',
          defaultValue: false,
        ) ??
        false;
    final int earlyMins =
        _storage?.getInt(
          'pre_adhan_${prayer}_early_minutes',
          defaultValue: prayer == 'fajr' ? 45 : 30,
        ) ??
        (prayer == 'fajr' ? 45 : 30);

    final bool iqamahEnabled =
        _storage?.getBool(
          'pre_adhan_${prayer}_iqamah_enabled',
          defaultValue: false,
        ) ??
        false;
    final int iqamahMins =
        _storage?.getInt(
          'pre_adhan_${prayer}_iqamah_minutes',
          defaultValue: prayer == 'maghrib' ? 10 : (prayer == 'fajr' ? 25 : 15),
        ) ??
        (prayer == 'maghrib' ? 10 : (prayer == 'fajr' ? 25 : 15));

    final reciterOptions = prayer == 'fajr'
        ? (_fajrRecitersAr)
        : (_standardRecitersAr);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.12)),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: primaryColor.withValues(alpha: 0.12),
          child: Icon(Icons.mosque, color: primaryColor, size: 20),
        ),
        title: Text(
          prayerName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          '${_getModeLabel(currentMode, isAr)} • ${preAdhanEnabled ? 'تنبيه: $currentOffset د' : 'التنبيه المسبق مغلق'}${earlyEnabled ? ' • مبكر: $earlyMins د' : ''}${iqamahEnabled ? ' • إقامة: $iqamahMins د' : ''}',
          style: TextStyle(fontSize: 12.5, color: Aya.textSecondary),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Adhan Alert Mode Dropdown
                Text(
                  'نمط تنبيه الأذان:',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.3,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.1),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: currentMode,
                      items: [
                        DropdownMenuItem(
                          value: 'real_reciter',
                          child: Text('أذان كامل (صوت المؤذن)'),
                        ),
                        DropdownMenuItem(
                          value: 'takbeer_only',
                          child: Text('التكبير فقط (١٥ ثانية)'),
                        ),
                        DropdownMenuItem(
                          value: 'beep',
                          child: Text('نغمة تنبيه قصيرة'),
                        ),
                        DropdownMenuItem(
                          value: 'vibrate',
                          child: Text('اهتزاز فقط'),
                        ),
                        DropdownMenuItem(
                          value: 'silent',
                          child: Text('إشعار صامت'),
                        ),
                        DropdownMenuItem(
                          value: 'off',
                          child: Text('إيقاف التنبيه'),
                        ),
                      ],
                      onChanged: (val) async {
                        if (val != null) {
                          await _storage?.setString(modeKey, val);
                          setState(() {});
                          _debouncedReschedule();
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Reciter Selection with Preview Button
                if (currentMode == 'real_reciter' ||
                    currentMode == 'takbeer_only') ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'المؤذن المفضل:',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      TextButton.icon(
                        icon: Icon(
                          _previewingReciter == currentReciter
                              ? Icons.stop_circle
                              : Icons.play_circle_fill,
                          color: primaryColor,
                          size: 20,
                        ),
                        label: Text(
                          _previewingReciter == currentReciter
                              ? ('إيقاف')
                              : ('استماع'),
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                        ),
                        onPressed: () {
                          _togglePreview(currentReciter, prayer == 'fajr');
                        },
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.1),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: reciterOptions.containsKey(currentReciter)
                            ? currentReciter
                            : 'mishary',
                        items: reciterOptions.entries.map((e) {
                          return DropdownMenuItem<String>(
                            value: e.key,
                            child: Text(
                              e.value,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) async {
                          if (val != null) {
                            await _storage?.setString(reciterKeyName, val);
                            if (reciterKeyName != 'fajr_adhan_reciter') {
                              await _storage?.setString('adhan_reciter', val);
                            }
                            setState(() {});
                            _debouncedReschedule();
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                const Divider(height: 1),
                const SizedBox(height: 14),

                // The reader's own on/off for this prayer's pre-adhan alert.
                ListTile(
                  key: ValueKey('pre_adhan_${prayer}_enabled_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'تنبيه قبل الأذان',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    'تنبيه يسبق الأذان بالدقائق التي تختارها',
                    style: TextStyle(fontSize: 11.5, color: Aya.textSecondary),
                  ),
                  trailing: _IosSwitch(
                    value: preAdhanEnabled,
                    onChanged: (val) async {
                        await _storage?.setBool('pre_adhan_${prayer}_enabled', val);
                        setState(() {});
                        _debouncedReschedule();
                      },
                  ),
                ),

                if (preAdhanEnabled) ...[
                  // Pre-Adhan Offset Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'وقت التنبيه المسبق:',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$currentOffset ${'دقيقة قبل الأذان'}',
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    // One minute at a time, all the way from a single minute to an
                    // hour. The stored values and the defaults are untouched.
                    min: 1,
                    max: 60,
                    divisions: 59,
                    value: currentOffset.toDouble().clamp(1.0, 60.0),
                    activeColor: primaryColor,
                    onChanged: (val) async {
                      await _storage?.setInt(offsetKey, val.toInt());
                      setState(() {});
                      _debouncedReschedule();
                    },
                  ),

                  // Pre-Adhan Alert Mode
                  Text(
                    'صوت التنبيه المسبق:',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: 0.1),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: currentPreMode,
                        items: [
                          DropdownMenuItem(
                            value: 'sound',
                            child: Text('نغمة تنبيه'),
                          ),
                          DropdownMenuItem(
                            value: 'vibrate',
                            child: Text('اهتزاز فقط'),
                          ),
                          DropdownMenuItem(
                            value: 'silent',
                            child: Text('إشعار صامت'),
                          ),
                          DropdownMenuItem(
                            value: 'off',
                            child: Text('إيقاف التنبيه المسبق'),
                          ),
                        ],
                        onChanged: (val) async {
                          if (val != null) {
                            await _storage?.setString(preModeKey, val);
                            setState(() {});
                            _debouncedReschedule();
                          }
                        },
                      ),
                    ),
                  ),
                ],

                const Divider(height: 24),

                // Multi-Reminders Header
                Row(
                  children: [
                    Icon(
                      Icons.more_time_rounded,
                      color: primaryColor,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'تنبيهات إضافية للصلاة (تنبيه متعدد):',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 1. Early Reminder Tile & Controls
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.2,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '⏰ تنبيه مبكر (استيقاظ / قيام)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'تنبيه إضافي قبل الأذان بوقت كافٍ',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Aya.textSecondary,
                          ),
                        ),
                        trailing: _IosSwitch(
                          value: earlyEnabled,
                          onChanged: (val) async {
                              await _storage?.setBool(
                                'pre_adhan_${prayer}_early_enabled',
                                val,
                              );
                              setState(() {});
                              _debouncedReschedule();
                            },
                        ),
                      ),
                      if (earlyEnabled) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'وقت التنبيه المبكر:',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$earlyMins ${'د قبل الأذان'}',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          min: 15,
                          max: 90,
                          divisions: 15,
                          value: earlyMins.toDouble().clamp(15.0, 90.0),
                          activeColor: primaryColor,
                          onChanged: (val) async {
                            await _storage?.setInt(
                              'pre_adhan_${prayer}_early_minutes',
                              val.toInt(),
                            );
                            setState(() {});
                            _debouncedReschedule();
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // 2. Post-Adhan / Iqamah Reminder Tile & Controls
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.2,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '🕌 تذكير الإقامة ومتابعة الأداء',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'تنبيه بعد الأذان لدخول موعد الإقامة أو الصلاة',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Aya.textSecondary,
                          ),
                        ),
                        trailing: _IosSwitch(
                          value: iqamahEnabled,
                          onChanged: (val) async {
                              await _storage?.setBool(
                                'pre_adhan_${prayer}_iqamah_enabled',
                                val,
                              );
                              setState(() {});
                              _debouncedReschedule();
                            },
                        ),
                      ),
                      if (iqamahEnabled) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'وقت تذكير الإقامة:',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$iqamahMins ${'د بعد الأذان'}',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          min: 5,
                          max: 45,
                          divisions: 8,
                          value: iqamahMins.toDouble().clamp(5.0, 45.0),
                          activeColor: primaryColor,
                          onChanged: (val) async {
                            await _storage?.setInt(
                              'pre_adhan_${prayer}_iqamah_minutes',
                              val.toInt(),
                            );
                            setState(() {});
                            _debouncedReschedule();
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlobalOptions(bool isAr, Color primaryColor, ThemeData theme) {
    final bool adhanSilent =
        _storage?.getBool('adhan_silent', defaultValue: false) ?? false;
    final bool postDua =
        _storage?.getBool('post_adhan_dua', defaultValue: true) ?? true;
    final bool autoDnd =
        _storage?.getBool('auto_dnd_enabled', defaultValue: false) ?? false;
    final int dndMins =
        _storage?.getInt('auto_dnd_minutes', defaultValue: 20) ?? 20;
    final bool escalating =
        _storage?.getBool('escalating_reminders', defaultValue: false) ?? false;
    final bool jumuah =
        _storage?.getBool('jumuah_reminder', defaultValue: true) ?? true;
    final int jumuahMins =
        _storage?.getInt('jumuah_minutes_before', defaultValue: 60) ?? 60;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          ListTile(
            key: const ValueKey('adhan_silent_switch'),
            title: Text('أذان بدون صوت'),
            subtitle: Text(
              'يصل الإشعار باسم الصلاة وتظهر شاشة الأذان، من غير صوت',
            ),
            trailing: _IosSwitch(
              value: adhanSilent,
              onChanged: (val) async {
                  await _storage?.setBool('adhan_silent', val);
                  setState(() {});
                  // The alarms already armed carry the sound they were armed with,
                  // so a change here has to reach them, not just the next run.
                  _debouncedReschedule();
                },
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: Text('إشعار دعاء ما بعد الأذان'),
            subtitle: Text('عرض إشعار دعاء الوسيلة والفضيلة بعد انتهاء الأذان'),
            trailing: _IosSwitch(
              value: postDua,
              onChanged: (val) async {
                  await _storage?.setBool('post_adhan_dua', val);
                  setState(() {});
                },
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: Text('وضع عدم الإزعاج التلقائي أثناء الصلاة'),
            subtitle: Text(
              'تفعيل الوضع الصامت تلقائياً عند وقت الصلاة واستعادته بعدها',
            ),
            trailing: _IosSwitch(
              value: autoDnd,
              onChanged: (val) async {
                  await _storage?.setBool('auto_dnd_enabled', val);
                  setState(() {});
                },
            ),
          ),
          if (autoDnd)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 10.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'مدة الوضع الصامت:',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: [15, 20, 25, 30, 45].contains(dndMins)
                            ? dndMins
                            : 20,
                        items: [15, 20, 25, 30, 45]
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(
                                  '$m ${'دقيقة'}',
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) async {
                          if (val != null) {
                            await _storage?.setInt('auto_dnd_minutes', val);
                            await _storage?.setInt('auto_dnd_duration', val);
                            setState(() {});
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 1),
          ListTile(
            title: Text('تنبيهات قرب انتهاء وقت الصلاة'),
            subtitle: Text(
              'تنبيه عاجل قبل ١٥ دقيقة من انتهاء النافذة الشرعية للصلاة',
            ),
            trailing: _IosSwitch(
              value: escalating,
              onChanged: (val) async {
                  await _storage?.setBool('escalating_reminders', val);
                  setState(() {});
                  _debouncedReschedule();
                },
            ),
          ),
          if (escalating)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 10.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'نهاية وقت العشاء المستحب:',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value:
                            _storage?.getString(
                              'isha_end_window_fiqh',
                              defaultValue: 'shafi',
                            ) ??
                            'shafi',
                        items: [
                          DropdownMenuItem(
                            value: 'shafi',
                            child: Text(
                              'منتصف الليل (الشافعية والجمهور)',
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'hanafi',
                            child: Text(
                              'ثلث الليل (الحنفية)',
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) async {
                          if (val != null) {
                            await _storage?.setString(
                              'isha_end_window_fiqh',
                              val,
                            );
                            setState(() {});
                            _debouncedReschedule();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 1),
          ListTile(
            title: Text('تنبيه خاص بصلاة الجمعة'),
            subtitle: Text('تنبيه مبكر يوم الجمعة للاستعداد للصلاة'),
            trailing: _IosSwitch(
              value: jumuah,
              onChanged: (val) async {
                  await _storage?.setBool('jumuah_reminder', val);
                  setState(() {});
                  _debouncedReschedule();
                },
            ),
          ),
          if (jumuah)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 10.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'التنبيه قبل صلاة الجمعة بـ:',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: [30, 45, 60, 90].contains(jumuahMins)
                            ? jumuahMins
                            : 60,
                        items: [30, 45, 60, 90]
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(
                                  '$m ${'دقيقة'}',
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) async {
                          if (val != null) {
                            await _storage?.setInt(
                              'jumuah_minutes_before',
                              val,
                            );
                            setState(() {});
                            _debouncedReschedule();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 1),
          // Hijri Date Offset (+/- 2 Days)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تعديل التاريخ الهجري:',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'تعديل اليوم ليتوافق مع رؤية الهلال المحلية',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.textTheme.bodyMedium?.color?.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value:
                          _storage?.getInt(
                            'hijri_day_offset',
                            defaultValue: 0,
                          ) ??
                          0,
                      items: [-2, -1, 0, 1, 2].map((off) {
                        final label = off == 0
                            ? ('تلقائي (0)')
                            : (off > 0 ? '+$off ${'يوم'}' : '$off ${'يوم'}');
                        return DropdownMenuItem(
                          value: off,
                          child: Text(
                            label,
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) async {
                        if (val != null) {
                          await _storage?.setInt('hijri_day_offset', val);
                          setState(() {});
                          _debouncedReschedule();
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // OEM AutoStart Helper Button
          ListTile(
            leading: Icon(Icons.battery_saver_rounded, color: primaryColor),
            title: Text(
              'إعدادات التشغيل التلقائي (حماية من الإغلاق)',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
              ),
            ),
            subtitle: Text(
              'تسهيل عمل الأذان في الخلفية على أجهزة شاومي وسامسونج وغيرها',
              style: const TextStyle(fontSize: 11.5),
            ),
            trailing: Icon(Icons.chevron_right, color: primaryColor),
            onTap: () async {
              await AdhanNativeController.instance.requestOemAutostart();
            },
          ),
        ],
      ),
    );
  }

  String _getModeLabel(String mode, bool isAr) {
    switch (mode) {
      case 'real_reciter':
        return 'أذان كامل';
      case 'takbeer_only':
        return 'تكبير فقط';
      case 'beep':
        return 'نغمة';
      case 'vibrate':
        return 'اهتزاز';
      case 'silent':
        return 'صامت';
      case 'off':
        return 'مغلق';
      default:
        return mode;
    }
  }
}

/// iOS-style switch used only on this screen: a green track when on and a white
/// knob that slides with the reading direction. The app has no shared switch
/// widget, so this stays local instead of restyling every SwitchListTile.
class _IosSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _IosSwitch({required this.value, required this.onChanged});

  static const Color _green = Color(0xFF34C759);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackOff = isDark ? const Color(0xFF39393D) : const Color(0xFFE9E9EA);
    return Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: 51,
          height: 31,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: value ? _green : trackOff,
            borderRadius: BorderRadius.circular(16),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: value
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
