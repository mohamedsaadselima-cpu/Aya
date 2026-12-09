part of 'settings_screen.dart';

extension SettingsAboutSection on _SettingsScreenState {
  List<Widget> _buildAboutSection(ThemeData theme) {
    final primary = theme.colorScheme.primary;

    return [
      // Section About & Support
      SettingsSectionHeader(
        icon: Icons.info_outline,
        title: "عن التطبيق والدعم",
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
              ListTile(
                leading: Icon(Icons.info_outline, color: primary),
                title: Text(
                  "حول تطبيق الندى",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  "معلومات الإصدار والتطوير",
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AboutScreen()),
                  );
                },
              ),
              ListTile(
                leading: Icon(Icons.description_outlined, color: primary),
                title: Text(
                  "التراخيص مفتوحة المصدر",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  "نصوص تراخيص التطبيق والمكتبات المستخدمة",
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'الندى',
                  applicationVersion: appVersion,
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
