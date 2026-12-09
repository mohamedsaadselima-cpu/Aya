part of 'settings_screen.dart';

extension SettingsNotificationsSection on _SettingsScreenState {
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
                    "أربع مرات في اليوم، ذكر كامل من أذكار التطبيق",
                    style: TextStyle(fontSize: 11, color: Aya.textSecondary),
                  ),
                  activeColor: primary,
                  value: _dhikrNotifications,
                  onChanged: _toggleDhikrNotifications,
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
