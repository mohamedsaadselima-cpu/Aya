part of 'settings_screen.dart';

extension SettingsNotificationsSection on _SettingsScreenState {
  /// How many dhikr a day the reader asked for, four until he says otherwise.
  int get _dhikrPerDay {
    final stored = widget.storage.getInt(
      'dhikr_per_day',
      defaultValue: NotificationService.dhikrPerDayDefault,
    );
    return stored.clamp(1, NotificationService.dhikrPerDayMax);
  }

  /// «أربع مرات في اليوم» reads right for four; the count has to agree with the
  /// number for every value the reader can pick.
  String _dhikrPerDayLabel(int n) {
    if (n == 1) return 'مرة واحدة في اليوم';
    if (n == 2) return 'مرتان في اليوم';
    if (n >= 3 && n <= 10) return '$n مرات في اليوم';
    return '$n مرة في اليوم';
  }

  /// The number is picked inside the row rather than typed on the list, in the
  /// app's own colours.
  Future<void> _pickDhikrPerDay() async {
    var chosen = _dhikrPerDay;
    final theme = Theme.of(context);
    final result = await showModalBottomSheet<int>(
      context: context,
      // The sheet's ground comes from the theme's own modal sheet colour, which
      // is opaque. It was set to the card fill, which is white at 3.5% over the
      // ground: over a sheet that reads as glass, and the settings rows behind
      // it showed through the title and the body text.
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'عدد الأذكار في اليوم',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Aya.gold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'بتتوزع على اليوم من الصبح للمساء، والذكر ما بيتكررش في نفس اليوم.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textTheme.bodyMedium?.color?.withValues(
                      alpha: 0.7,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      key: const ValueKey('dhikr_per_day_minus'),
                      onPressed: chosen > 1
                          ? () => setSheetState(() => chosen--)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 76,
                      child: Text(
                        '$chosen',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Aya.gold,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      key: const ValueKey('dhikr_per_day_plus'),
                      onPressed: chosen < NotificationService.dhikrPerDayMax
                          ? () => setSheetState(() => chosen++)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _dhikrPerDayLabel(chosen),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: theme.textTheme.bodyMedium?.color?.withValues(
                      alpha: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('dhikr_per_day_save'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Aya.gold,
                      foregroundColor: Aya.ground,
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(chosen),
                    child: const Text('حفظ'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (result == null || result == _dhikrPerDay) return;
    await widget.storage.setInt('dhikr_per_day', result);
    updateState(() {});
    try {
      await NotificationService().scheduleDhikrReminders(widget.storage);
    } catch (_) {}
  }

  Future<void> _toggleMorningAzkarReminder(bool val) async {
    updateState(() {
      _morningAzkarReminder = val;
    });
    await widget.storage.setBool('morning_azkar_reminder', val);
    try {
      await NotificationService().scheduleDailyReminders(widget.storage);
    } catch (_) {}
  }

  Future<void> _toggleDhikrNotifications(bool val) async {
    updateState(() {
      _dhikrNotifications = val;
    });
    await widget.storage.setBool('dhikr_notifications', val);
    try {
      await NotificationService().scheduleDhikrReminders(widget.storage);
    } catch (_) {}
  }

  Future<void> _toggleEveningAzkarReminder(bool val) async {
    updateState(() {
      _eveningAzkarReminder = val;
    });
    await widget.storage.setBool('evening_azkar_reminder', val);
    try {
      await NotificationService().scheduleDailyReminders(widget.storage);
    } catch (_) {}
  }

  Future<void> _toggleTodaysVerseReminder(bool val) async {
    updateState(() {
      _todaysVerseReminder = val;
    });
    await widget.storage.setBool('todays_verse_reminder', val);
    try {
      await NotificationService().scheduleDailyReminders(widget.storage);
    } catch (_) {}
  }

  Future<void> _toggleIslamicEventsEnabled(bool val) async {
    updateState(() {
      _islamicEventsEnabled = val;
    });
    await widget.storage.setBool('islamic_events_enabled', val);
    try {
      await _rescheduleAlarms();
    } catch (_) {}
  }

  Future<void> _togglePrayerTrackerReminder(bool val) async {
    updateState(() {
      _prayerTrackerReminder = val;
    });
    await widget.storage.setBool('prayer_tracker_reminder', val);
    try {
      await _rescheduleAlarms();
    } catch (_) {}
  }

  Future<void> _changeNotificationLang(String val) async {
    updateState(() {
      _notificationLang = val;
    });
    await widget.storage.setString('notification_lang', val);
    try {
      await NotificationService().scheduleDailyReminders(widget.storage);
    } catch (_) {}
    _debouncedReschedule();
  }

  Future<void> _changeDefaultAdhanReciter(String val) async {
    updateState(() {
      _adhanReciter = val;
    });
    await widget.storage.setString('adhan_reciter', val);
    for (final p in ['dhuhr', 'asr', 'maghrib', 'isha']) {
      await widget.storage.setString('adhan_reciter_$p', val);
    }
    _debouncedReschedule();
  }

  List<Widget> _buildNotificationsSection(ThemeData theme) {
    final primary = theme.colorScheme.primary;

    final standardReciters = {
            'mishary': 'مشاري العفاسي (الكويت)',
            'abdul_basit': 'عبد الباسط عبد الصمد (مصر)',
            'manssour': 'منصور الزهراني (السعودية)',
            'maghriby': 'نور الدين الهذيوي (القدس)',
            'kazabri': 'عمر القزابري (المغرب)',
            'riad': 'رياض الجزائري (الجزائر)',
            'nakshabandi': 'سيد النقشبندي (مصر)',
          };

    return [
      // === SECTION 1: ADHAN & ALERTS ===
      SettingsSectionHeader(
        icon: Icons.notifications_active_outlined,
        title: 'الأذان والتنبيهات',
      ),
      Card(
        color: Aya.cardFill,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: (Theme.of(context).textTheme.bodyLarge?.color ?? Aya.textPrimary)
                .withValues(alpha: 0.1),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
                // 1. Notification Language (independent of app language)
                ListTile(
                  leading: Icon(Icons.language_outlined, color: primary),
                  title: Text(
                    "لغة الإشعارات والتنبيهات",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "تحديد لغة نصوص الأذان والتنبيهات بشكل مستقل",
                  ),
                  trailing: SettingsValueChip<String>(
                    value: _notificationLang,
                    label: 'لغة الإشعارات',
                    items: [
                      DropdownMenuItem(
                        value: 'follow_app',
                        child: Text("حسب لغة التطبيق"),
                      ),
                      DropdownMenuItem(
                        value: 'ar',
                        child: Text("العربية (Arabic)"),
                      ),
                      DropdownMenuItem(
                        value: 'en',
                        child: Text("الإنجليزية (English)"),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        _changeNotificationLang(val);
                      }
                    },
                  ),
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),

                // 3. Default Adhan Reciter Voice
                ListTile(
                  leading: Icon(Icons.record_voice_over_outlined, color: primary),
                  title: Text(
                    "صوت الأذان العام المفضل",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "المؤذن الافتراضي لجميع مواقيت الصلاة",
                  ),
                  trailing: SettingsValueChip<String>(
                    value: standardReciters.containsKey(_adhanReciter) ? _adhanReciter : 'mishary',
                    label: 'صوت المؤذن',
                    items: standardReciters.entries.map((e) {
                      return DropdownMenuItem<String>(
                        value: e.key,
                        child: Text(e.value),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        _changeDefaultAdhanReciter(val);
                      }
                    },
                  ),
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),

                // 4. Per-Prayer & Multi-Reminder Customization Sub-screen
                ListTile(
                  leading: Icon(Icons.tune_outlined, color: primary),
                  title: Text(
                    "تخصيص الأذان والتنبيهات المتعددة (لكل صلاة)",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "تخصيص كل صلاة على حدة، تنبيهات مبكرة، وتنبيه الإقامة",
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdhanSettingsScreen()),
                    );
                  },
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),

                // Adhan Stop Gesture
                ListTile(
                  leading: Icon(Icons.gesture_outlined, color: primary),
                  title: Text(
                    "إيقاف الأذان بالإيماءات",
                  ),
                  subtitle: Text(
                    "إيقاف الأذان بأزرار الصوت أو قلب الهاتف",
                  ),
                  trailing: SettingsValueChip<String>(
                    value: _athanStopGesture,
                    label: 'طريقة إيقاف الأذان',
                    items: [
                      DropdownMenuItem(
                        value: 'both',
                        child: Text("أزرار الصوت وقلب الشاشة"),
                      ),
                      DropdownMenuItem(
                        value: 'volume_only',
                        child: Text("أزرار الصوت فقط"),
                      ),
                      DropdownMenuItem(
                        value: 'flip_only',
                        child: Text("قلب الشاشة فقط"),
                      ),
                      DropdownMenuItem(
                        value: 'none',
                        child: Text("إيقاف من التطبيق فقط"),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        _changeAthanStopGesture(val);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

      // === SECTION 2: DAILY REMINDERS ===
      SettingsSectionHeader(
        icon: Icons.notifications_paused_outlined,
        title: 'التذكيرات اليومية والإسلامية',
      ),
      Card(
        color: Aya.cardFill,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: (Theme.of(context).textTheme.bodyLarge?.color ?? Aya.textPrimary)
                .withValues(alpha: 0.1),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: [
                SwitchListTile(
                  secondary: Icon(Icons.wb_sunny_outlined, color: primary),
                  title: Text(
                    "تذكير أذكار الصباح",
                  ),
                  activeColor: primary,
                  value: _morningAzkarReminder,
                  onChanged: _toggleMorningAzkarReminder,
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),
                SwitchListTile(
                  secondary: Icon(Icons.notifications_active_outlined, color: primary),
                  title: Text(
                    "ذكر في الإشعارات",
                  ),
                  subtitle: Text(
                    "${_dhikrPerDayLabel(_dhikrPerDay)}، ذكر كامل من أذكار التطبيق",
                    style: TextStyle(fontSize: 11, color: Aya.textSecondary),
                  ),
                  activeColor: primary,
                  value: _dhikrNotifications,
                  onChanged: _toggleDhikrNotifications,
                ),
                if (_dhikrNotifications)
                  ListTile(
                    key: const ValueKey('dhikr_per_day_row'),
                    contentPadding: const EdgeInsetsDirectional.only(
                      start: 56,
                      end: 16,
                    ),
                    dense: true,
                    leading: Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: primary,
                    ),
                    title: Text(
                      'عدد الأذكار في اليوم',
                      style: const TextStyle(fontSize: 13),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_dhikrPerDay',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_left,
                          size: 18,
                          color: Aya.textSecondary,
                        ),
                      ],
                    ),
                    onTap: _pickDhikrPerDay,
                  ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),
                SwitchListTile(
                  secondary: Icon(Icons.nights_stay_outlined, color: primary),
                  title: Text(
                    "تذكير أذكار المساء",
                  ),
                  activeColor: primary,
                  value: _eveningAzkarReminder,
                  onChanged: _toggleEveningAzkarReminder,
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),
                SwitchListTile(
                  secondary: Icon(Icons.menu_book_outlined, color: primary),
                  title: Text(
                    "تذكير آية اليوم",
                  ),
                  activeColor: primary,
                  value: _todaysVerseReminder,
                  onChanged: _toggleTodaysVerseReminder,
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),
                SwitchListTile(
                  secondary: Icon(Icons.event_outlined, color: primary),
                  title: Text(
                    "تنبيهات المناسبات الإسلامية",
                  ),
                  subtitle: Text(
                    "تنبيه يوم الجمعة والأعياد ونهار الأيام المباركة",
                  ),
                  activeColor: primary,
                  value: _islamicEventsEnabled,
                  onChanged: _toggleIslamicEventsEnabled,
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),
                SwitchListTile(
                  secondary: Icon(Icons.task_alt_outlined, color: primary),
                  title: Text(
                    "تذكير متتبع الصلوات",
                  ),
                  subtitle: Text(
                    "سؤال سريع قبل الصلاة التالية لتسجيل صلاتك",
                  ),
                  activeColor: primary,
                  value: _prayerTrackerReminder,
                  onChanged: _togglePrayerTrackerReminder,
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),
                ListTile(
                  leading: Icon(Icons.brightness_3_outlined, color: primary),
                  title: Text(
                    "تنبيهات شهر رمضان (الإمساك والإفطار)",
                  ),
                  subtitle: Text(
                    "ضبط وقت التنبيه قبل السحور والإفطار",
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RamadanRemindersScreen(storage: widget.storage),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ];
  }
}
