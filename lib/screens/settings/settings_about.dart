part of 'settings_screen.dart';

extension SettingsAboutSection on _SettingsScreenState {
  List<Widget> _buildAboutSection(ThemeData theme) {
    final isAr = TranslationService.isArabic;
    final primary = theme.colorScheme.primary;

    return [
      // Section About & Support
      SettingsSectionHeader(
        icon: Icons.info_outline,
        title: isAr ? "عن التطبيق والدعم" : "About & Support",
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
                  isAr ? "حول تطبيق الندى" : "About Al Nada App",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  isAr ? "معلومات الإصدار والتطوير" : "App version and development credits",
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
                  isAr ? "التراخيص مفتوحة المصدر" : "Open-source licences",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  isAr
                      ? "نصوص تراخيص التطبيق والمكتبات المستخدمة"
                      : "Licence texts for the app and the libraries it uses",
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: isAr ? 'الندى' : 'Al Nada',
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
