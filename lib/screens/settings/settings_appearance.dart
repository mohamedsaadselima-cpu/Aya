part of 'settings_screen.dart';

extension SettingsAppearanceSection on _SettingsScreenState {
  Future<void> _changeFirstDayOfWeek(int day) async {
    updateState(() {
      _firstDayOfWeek = day;
    });
    await widget.storage.setInt('first_day_of_week', day);
  }

  /// Switches the palette. The tokens are read through [ayaMode], so setting
  /// it and rebuilding is the whole change; the choice is stored so the next
  /// launch opens in the palette the user left it in.
  Future<void> _changeThemeMode(String? value) async {
    await applyThemeChoice(widget.storage, ayaThemeChoiceFromStorage(value));
    updateState(() {});
  }

  List<Widget> _buildAppearanceSection(ThemeData theme) {

    final primary = theme.colorScheme.primary;

    return [
      // Section Personalization
      SettingsSectionHeader(
        icon: Icons.palette_outlined,
        title: 'التخصيص والمظهر',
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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              // Quran Font — hidden while only the King Fahd face is allowed
              // (Aya.ayahFonts). Restoring a face is one line there.
              if (Aya.ayahFonts.length > 1) ...[
                ListTile(
                  leading: Icon(Icons.font_download_outlined, color: primary),
                  title: Text('خط نص القرآن'),
                  subtitle: Text('اختر نوع الخط لعرض النص القرآني'),
                  trailing: SettingsValueChip<String>(
                    value: _quranFont,
                    label: 'خط المصحف',
                    items: [
                      for (final face in Aya.ayahFonts)
                        DropdownMenuItem(
                          value: face.key,
                          child: Text(face.labelAr),
                        ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        _changeFont(val);
                      }
                    },
                  ),
                ),
                Divider(
                  height: 1,
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                ),
              ],

              // Palette: the deep green ground the app was built in, or the
              // warm cream one beside it.
              ListTile(
                leading: Icon(Icons.palette_outlined, color: primary),
                title: Text('مظهر التطبيق'),
                subtitle: Text('تلقائي، أو نهاري، أو ليلي'),
                trailing: SettingsValueChip<String>(
                  value: ayaThemeChoiceToStorage(
                    ayaThemeChoiceFromStorage(
                      widget.storage.getString(ayaThemeModeKey),
                    ),
                  ),
                  label: 'مظهر التطبيق',
                  items: const [
                    DropdownMenuItem(value: 'auto', child: Text('تلقائي')),
                    DropdownMenuItem(value: 'dew', child: Text('نهاري')),
                    DropdownMenuItem(value: 'dark', child: Text('ليلي')),
                  ],
                  onChanged: _changeThemeMode,
                ),
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // First Day of Week
              ListTile(
                leading: Icon(Icons.today_outlined, color: primary),
                title: Text('أول يوم في الأسبوع'),
                trailing: SettingsValueChip<int>(
                  value: _firstDayOfWeek,
                  label: 'أول يوم في الأسبوع',
                  items: [
                    DropdownMenuItem(value: 6, child: Text('السبت')),
                    DropdownMenuItem(value: 7, child: Text('الأحد')),
                    DropdownMenuItem(value: 1, child: Text('الإثنين')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      _changeFirstDayOfWeek(val);
                    }
                  },
                ),
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // 24h Clock Format
              SwitchListTile(
                secondary: Icon(Icons.schedule, color: primary),
                title: Text(
                  "تنسيق الوقت ٢٤ ساعة",
                ),
                subtitle: Text(
                  "عرض أوقات الصلاة بتنسيق ٢٤ ساعة بدلاً من ١٢ ساعة",
                ),
                activeColor: primary,
                value: _use24hFormat,
                onChanged: _toggleUse24hFormat,
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Swipe Navigation
              SwitchListTile(
                secondary: Icon(Icons.swipe_outlined, color: primary),
                title: Text(
                  "سحب الشاشة للانتقال بين السور",
                ),
                subtitle: Text(
                  "اسحب لليمين أو اليسار للانتقال إلى السورة التالية أو السابقة",
                ),
                activeColor: primary,
                value: _swipeSurahNavigation,
                onChanged: _toggleSwipeSurahNavigation,
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Keep Screen Awake
              SwitchListTile(
                secondary: Icon(Icons.screen_lock_portrait_outlined, color: theme.colorScheme.primary),
                title: Text('إبقاء الشاشة مضيئة'),
                subtitle: Text('منع انطفاء الشاشة أثناء قراءة القرآن'),
                activeColor: theme.colorScheme.primary,
                value: _keepScreenAwake,
                onChanged: _toggleKeepScreenAwake,
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
