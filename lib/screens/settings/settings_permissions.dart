part of 'settings_screen.dart';

extension SettingsPermissionsSection on _SettingsScreenState {
  List<Widget> _buildPermissionsSection(ThemeData theme) {
    final allGranted = _exactAlarmPermitted && _notificationPermitted && _locationPermitted;

    return [
      // Section Permissions & Health Diagnostics
      SettingsSectionHeader(
        icon: Icons.health_and_safety_outlined,
        title: 'الأذونات واعتمادية التنبيهات',
        iconColor: allGranted ? Aya.goldMid : Aya.danger,
      ),

      // Summary Status Card
      Card(
        elevation: 0,
        color: allGranted ? Aya.cardFill.withValues(alpha: 0.2)   : Aya.danger.withValues(alpha: 0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: allGranted ? Aya.cardFill.withValues(alpha: 0.3)   : Aya.danger.withValues(alpha: 0.5),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Row(
            children: [
              Icon(
                allGranted ? Icons.check_circle_outline : Icons.warning_amber_outlined,
                color: allGranted ? Aya.gold : Aya.goldMid,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allGranted
                          ? ('الأذونات والمنبهات في حالة ممتازة 🟢')
                          : ('بعض الأذونات تتطلب الضبط 🟡'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      allGranted
                          ? ('تأكد من ضبط التشغيل التلقائي في أجهزة شاومي وهواوي وسامسونج')
                          : ('انقر على الأذونات المتبقية لتفعيلها لضمان وصول الأذان'),
                      style: const TextStyle(fontSize: 12, color: Aya.textTertiary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),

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
              _buildPermissionStatusTile(
                icon: Icons.alarm_on_outlined,
                title: 'المنبهات الدقيقة (دقة الأذان)',
                subtitle: 'مطلوب للتنبيه الدقيق على أندرويد 12+',
                isGranted: _exactAlarmPermitted,
                onTap: _requestExactAlarm,
              ),
              _buildDivider(),
              _buildPermissionStatusTile(
                icon: Icons.notifications_active_outlined,
                title: "الإشعارات",
                subtitle: "إشعارات الأذان والتهجُّد والأذكار اليومية",
                isGranted: _notificationPermitted,
                onTap: _requestNotificationPermission,
              ),
              _buildDivider(),
              _buildPermissionStatusTile(
                icon: Icons.location_on_outlined,
                title: "خدمات الموقع",
                subtitle: "حساب مواقيت الصلاة واتجاه القبلة تلقائياً",
                isGranted: _locationPermitted,
                onTap: _requestLocationPermission,
              ),
              if (_fullScreenIntentPermitted != null) ...[
                _buildDivider(),
                _buildPermissionStatusTile(
                  icon: Icons.open_in_full_rounded,
                  title: "شاشة الأذان الكاملة",
                  subtitle: "إظهار شاشة الأذان فوق شاشة القفل. بدونها يظهر الأذان كتنبيه عادي فقط",
                  isGranted: _fullScreenIntentPermitted!,
                  onTap: _requestFullScreenIntentPermission,
                ),
              ],
              _buildDivider(),
              _buildPermissionStatusTile(
                icon: Icons.do_not_disturb_outlined,
                title: "وصول وضع عدم الإزعاج",
                subtitle: "كتم صوت الهاتف تلقائياً أثناء وقت الصلاة",
                isGranted: _dndPolicyPermitted,
                onTap: _requestDndPermission,
              ),
              _buildDivider(),
              ListTile(
                leading: const Icon(Icons.launch_outlined, color: Aya.goldMid),
                title: Text(
                  "إعدادات التشغيل التلقائي (OEM)",
                ),
                subtitle: Text(
                  "حماية الأذان من الإغلاق في هواتف (Xiaomi, Samsung, Huawei, Oppo...)",
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  AdhanNativeController.instance.requestOemAutostart();
                },
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
    );
  }

  Widget _buildPermissionStatusTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isGranted,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: isGranted ? Aya.goldMid : Aya.goldMid),
      title: Text(title),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: PermissionStatusBadge(
        isGranted: isGranted,
        grantedLabel: "مفعل",
        requiredLabel: "إعداد مطلوب",
      ),
      onTap: isGranted ? null : onTap,
    );
  }
}
