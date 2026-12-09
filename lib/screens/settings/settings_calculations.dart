part of 'settings_screen.dart';

extension SettingsCalculationsSection on _SettingsScreenState {
  List<Widget> _buildCalculationsSection(ThemeData theme) {
    final isAr = true;

    final primary = theme.colorScheme.primary;

    return [
      // Section Prayer Times
      SettingsSectionHeader(
        icon: Icons.mosque_outlined,
        title: 'مواقيت الصلاة والحساب',
      ),
      Card(
        color: Aya.cardFill,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color:
                (Theme.of(context).textTheme.bodyLarge?.color ?? Aya.textPrimary)
                    .withValues(alpha: 0.1),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              // Calculation Method
              ListTile(
                leading: Icon(Icons.calculate_outlined, color: primary),
                title: Text('طريقة الحساب'),
                subtitle: Text(
                  _calcMethod == 0
                      ? ('تلقائي: ${_getSmartMethodName(isAr)}')
                      : _calcMethod == -1
                      ? ('فجر: ${_customFajrAngle.toStringAsFixed(1)}° • عشاء: ${_customIshaAngle.toStringAsFixed(1)}°')
                      : 'إعدادات الحساب',
                ),
                trailing: SettingsValueChip<int>(
                  value: _calcMethod,
                  label: 'طريقة الحساب',
                  items: [
                    DropdownMenuItem(
                      value: 0,
                      child: Text(
                        "تلقائي (حسب الموقع)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 1,
                      child: Text(
                        "جامعة العلوم الإسلامية بكراتشي",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 2,
                      child: Text(
                        "أمريكا الشمالية (ISNA)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 3,
                      child: Text(
                        "رابطة العالم الإسلامي",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 4,
                      child: Text(
                        "جامعة أم القرى (مكة)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 5,
                      child: Text(
                        "الهيئة المصرية العامة للمساحة",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 6,
                      child: Text(
                        "ديوان الوقف السني (العراق)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 10,
                      child: Text(
                        "وزارة الأوقاف (قطر)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 11,
                      child: Text(
                        "المجلس الإسلامي السنغافوري",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 12,
                      child: Text(
                        "اتحاد المنظمات (فرنسا)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 13,
                      child: Text(
                        "تركيا (الشؤون الدينية)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 14,
                      child: Text(
                        "الإدارة الدينية (روسيا)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 16,
                      child: Text(
                        "الهيئة العامة للأوقاف (الإمارات)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: -1,
                      child: Text(
                        "مخصص (زوايا الفجر والعشاء)",
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      _changeCalcMethod(val);
                    }
                  },
                ),
              ),
              if (_calcMethod == -1) ...[
                Divider(
                  height: 1,
                  color: Theme.of(
                    context,
                  ).dividerColor.withValues(alpha: 0.1),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: primary.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.tune, size: 18, color: primary),
                          const SizedBox(width: 8),
                          Text(
                            'ضبط الزوايا الفلكية المخصصة',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildAngleSlider(
                        context: context,
                        label: 'زاوية الفجر (درجة)',
                        value: _customFajrAngle,
                        min: 10.0,
                        max: 22.0,
                        primaryColor: primary,
                        onChanged: _changeCustomFajrAngle,
                      ),
                      const SizedBox(height: 10),
                      _buildAngleSlider(
                        context: context,
                        label: 'زاوية العشاء (درجة)',
                        value: _customIshaAngle,
                        min: 10.0,
                        max: 22.0,
                        primaryColor: primary,
                        onChanged: _changeCustomIshaAngle,
                      ),
                    ],
                  ),
                ),
              ],
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Asr Method
              ListTile(
                leading: Icon(
                  Icons.access_time_filled_outlined,
                  color: primary,
                ),
                title: Text('حساب العصر'),
                subtitle: Text('اختر المذهب الفقهي للحساب'),
                trailing: SettingsValueChip<int>(
                  value: _asrMethod,
                  label: 'مذهب صلاة العصر',
                  items: [
                    DropdownMenuItem(
                      value: 0,
                      child: Text(
                        "جمهور العلماء (الشافعي/المالكي/الحنبلي)",
                      ),
                    ),
                    DropdownMenuItem(
                      value: 1,
                      child: Text("المذهب الحنفي"),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      _changeAsrMethod(val);
                    }
                  },
                ),
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Fine-Tune Navigation Tile
              ListTile(
                leading: Icon(Icons.tune_outlined, color: primary),
                title: Text(
                  'تعديل مواقيت الصلاة (بالدقائق)',
                ),
                subtitle: Text(
                  'تقديم أو تأخير دقائق لضبط المواعيد حسب مسجدك المحلي',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PrayerTimeAdjustScreen(storage: widget.storage),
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

  Widget _buildAngleSlider({
    required BuildContext context,
    required String label,
    required double value,
    required double min,
    required double max,
    required Color primaryColor,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${value.toStringAsFixed(1)}°',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: primaryColor,
            thumbColor: primaryColor,
            inactiveTrackColor: primaryColor.withValues(alpha: 0.2),
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: ((max - min) * 2).toInt(),
            onChanged: (v) {
              final rounded = (v * 2).round() / 2.0;
              onChanged(rounded);
            },
          ),
        ),
      ],
    );
  }
}
