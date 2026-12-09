part of 'settings_screen.dart';

extension SettingsAudioSection on _SettingsScreenState {
  List<Widget> _buildAudioSection(ThemeData theme) {
    final primary = theme.colorScheme.primary;

    return [
      // Section Quran & Audio
      SettingsSectionHeader(
        icon: Icons.menu_book_outlined,
        title: 'القرآن والتلاوة والصوت',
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
              // Qira'at Recitations Tile
              ListTile(
                leading: Icon(Icons.record_voice_over_outlined, color: primary),
                title: Text(
                  'تلاوات القراءات',
                ),
                subtitle: Text(
                  'الاستماع للروايات المختلفة مثل ورش وقالون',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const QiraatScreen(),
                    ),
                  );
                },
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Quran Downloads Tile
              ListTile(
                leading: Icon(Icons.download_for_offline_outlined, color: primary),
                title: Text('إدارة التحميلات'),
                subtitle: Text('تحميل سور القرآن للاستماع بدون إنترنت'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => QuranDownloadScreen(storage: widget.storage),
                    ),
                  );
                },
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Continuous Recitation
              SwitchListTile(
                secondary: Icon(Icons.play_circle_outline, color: primary),
                title: Text('تلاوة متواصلة'),
                subtitle: Text('تشغيل الآية التالية تلقائياً'),
                activeColor: primary,
                value: _continuousPlay,
                onChanged: _toggleContinuousPlay,
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),
              SwitchListTile(
                secondary: Icon(Icons.border_clear_outlined, color: primary),
                title: Text(
                  "إخفاء حدود القراءة المتواصلة",
                ),
                subtitle: Text(
                  "إزالة الحواف والظلال لتصبح الصفحات متصلة تماماً",
                ),
                activeColor: primary,
                value: _hideContinuousBorders,
                onChanged: _toggleHideContinuousBorders,
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Auto-Bookmark
              SwitchListTile(
                secondary: Icon(Icons.bookmark_add_outlined, color: primary),
                title: Text(
                  "حفظ المرجعية تلقائياً",
                ),
                subtitle: Text(
                  "حفظ الآية الحالية كعلامة مرجعية تلقائياً عند البدء بتشغيل التلاوة",
                ),
                activeColor: primary,
                value: _autoBookmark,
                onChanged: _toggleAutoBookmark,
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Immersive Reader
              SwitchListTile(
                secondary: Icon(Icons.fullscreen_outlined, color: primary),
                title: Text(
                  "وضع القارئ الغامر",
                ),
                subtitle: Text(
                  "إخفاء أشرطة النظام أثناء قراءة القرآن لتقليل التشتيت",
                ),
                activeColor: primary,
                value: _immersiveReader,
                onChanged: _toggleImmersiveReader,
              ),
              Divider(
                height: 1,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),

              // Refresh Reciters List
              ValueListenableBuilder<bool>(
                valueListenable: RecitersCacheService.loadingNotifier,
                builder: (context, loading, _) {
                  return ListTile(
                    leading: loading
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primary,
                            ),
                          )
                        : Icon(Icons.refresh, color: primary),
                    title: Text(
                      'تحديث قائمة القراء',
                    ),
                    subtitle: Text(
                      'جلب أحدث قائمة القراء من الخادم',
                    ),
                    onTap: loading
                        ? null
                        : () async {
                            final messenger = ScaffoldMessenger.of(context);
                            try {
                              await RecitersCacheService.refresh();
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تم تحديث قائمة القراء بنجاح',
                                    ),
                                    backgroundColor: Aya.gold,
                                  ),
                                );
                              }
                            } catch (_) {
                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'فشل تحديث قائمة القراء',
                                    ),
                                    backgroundColor: Aya.danger,
                                  ),
                                );
                              }
                            }
                          },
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
