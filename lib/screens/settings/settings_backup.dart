part of 'settings_screen.dart';

extension SettingsBackupSection on _SettingsScreenState {
  static const _platform = MethodChannel('com.quran.aya/system');

  List<Widget> _buildBackupSection(ThemeData theme) {
    final isArabic = true;
    final primary = theme.colorScheme.primary;
    return [
      // Section Data & Backup
      SettingsSectionHeader(
        icon: Icons.storage_outlined,
        title: "إدارة البيانات والنسخ الاحتياطي",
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
                leading: Icon(Icons.upload_outlined, color: primary),
                title: Text("تصدير البيانات"),
                subtitle: Text(
                  "مشاركة نسخة احتياطية من الإشارات والإعدادات",
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () async {
                  try {
                    await BackupService.shareBackup();
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${"فشل"}: $e')),
                      );
                    }
                  }
                },
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),
              ListTile(
                leading: Icon(Icons.download_outlined, color: primary),
                title: Text("استيراد البيانات"),
                subtitle: Text(
                  "استعادة من نسخة احتياطية سابقة",
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () async {
                  try {
                    final path = await _platform
                        .invokeMethod<String?>('pickFile');
                    if (path == null || path.isEmpty) return;

                    final content =
                        await BackupService.readBackupFromPath(path);
                    if (content == null) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "تعذر فتح الملف. تأكد أنه ملف JSON صالح.",
                            ),
                          ),
                        );
                      }
                      return;
                    }

                    final data =
                        jsonDecode(content) as Map<String, dynamic>;
                    final count = await BackupService.importData(data);
                    await _rescheduleAlarms();
                    await NotificationService().scheduleDailyReminders(
                      widget.storage,
                    );
                    if (mounted) {
                      widget.onThemeChanged();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "✅ تم استيراد $count عنصر بنجاح",
                          ),
                          backgroundColor: Aya.gold,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${"فشل"}: $e',
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),
              ListTile(
                leading: Icon(Icons.cleaning_services_outlined, color: primary),
                title: Text("إدارة التخزين والتخزين المؤقت"),
                subtitle: Text(
                  "مسح الملفات المؤقتة وذاكرة التخزين التلقائية",
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: Theme.of(context).cardColor,
                      title: Text(
                        "مسح ذاكرة التخزين؟",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      content: Text(
                        "سيتم حذف الملفات المؤقتة فقط. لن تفقد إشاراتك أو إعداداتك.",
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text('إلغاء'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(
                            "مسح",
                          ),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    try {
                      final tempDir = await getTemporaryDirectory();
                      if (await tempDir.exists()) {
                        final entities = tempDir.listSync();
                        for (final entity in entities) {
                          try {
                            entity.deleteSync(recursive: true);
                          } catch (_) {}
                        }
                      }
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "✅ تم مسح ذاكرة التخزين المؤقت.",
                            ),
                            backgroundColor: Aya.gold,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${"فشل"}: $e'),
                          ),
                        );
                      }
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),

      // Separate Danger Card for Reset Settings
      Card(
        color: Aya.danger.withValues(alpha: 0.15),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Aya.danger.withValues(alpha: 0.3),
          ),
        ),
        child: ListTile(
          leading: const Icon(Icons.restart_alt, color: Aya.danger),
          title: Text(
            'إعادة ضبط الإعدادات',
            style: const TextStyle(color: Aya.danger, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            "إعادة ضبط جميع الإعدادات إلى وضعها الافتراضي الاصلي",
            style: const TextStyle(fontSize: 12),
          ),
          onTap: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text('إعادة ضبط الإعدادات'),
                content: Text(
                  "هل أنت أصلًا متأكد من إعادة ضبط كافة الإعدادات؟",
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text('إلغاء'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Aya.danger),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(
                      "إعادة ضبط",
                      style: const TextStyle(color: Aya.textPrimary),
                    ),
                  ),
                ],
              ),
            );
            if (confirm == true) {
              await NotificationService().cancelAllNotifications();
              await widget.storage.clearAll();
              if (mounted) {
                widget.onThemeChanged();
                Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
              }
            }
          },
        ),
      ),
    ];
  }
}
