import 'package:flutter/material.dart';

import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../theme/aya_design.dart';
import 'about_screen.dart';
import 'azkar_screen.dart';
import 'bookmarks_screen.dart';
import 'fiqh/fiqh_screen.dart';
import 'hadith_screen.dart';
import 'prophets_stories_screen.dart';
import 'prayer_tracker_screen.dart';
import 'qibla_screen.dart';
import 'quran_download_screen.dart';
import 'quran_screen.dart';
import 'salah_guide_screen.dart';
import 'settings/settings_screen.dart';
import 'sirah_screen.dart';

/// The fourth tab: everything that used to be its own tab, plus the library
/// and the app settings, as one calm list.
class MoreScreen extends StatelessWidget {
  final StorageService storage;
  final VoidCallback onThemeChanged;
  final ValueChanged<int> onOpenPrayerTab;

  const MoreScreen({
    super.key,
    required this.storage,
    required this.onThemeChanged,
    required this.onOpenPrayerTab,
  });

  void _push(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final ar = TranslationService.isArabic;

    return AyaBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Aya.gutter,
            14,
            Aya.gutter,
            24,
          ),
          children: [
            Center(
              child: Text(ar ? 'المزيد' : 'More', style: Aya.screenTitle),
            ),
            const SizedBox(height: 20),
            AyaEyebrow(ar ? 'القرآن والذكر' : 'Quran and dhikr'),
            const SizedBox(height: 8),
            AyaGroup(
              children: [
                AyaRow(
                  flat: true,
                  icon: Icons.menu_book_outlined,
                  title: TranslationService.t('quran'),
                  onTap: () => _push(
                    context,
                    Scaffold(backgroundColor: Aya.ground, body: QuranScreen(storage: storage)),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.auto_stories_outlined,
                  title: ar ? 'الحديث الشريف' : 'Hadith',
                  onTap: () => _push(
                    context,
                    HadithScreen(storage: storage),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.auto_awesome_outlined,
                  title: ar ? 'الأذكار والأدعية' : 'Azkar and duas',
                  onTap: () => _push(
                    context,
                    Scaffold(backgroundColor: Aya.ground, body: AzkarScreen(storage: storage)),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.bookmark_border,
                  title: ar ? 'العلامات المرجعية' : 'Bookmarks',
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            BookmarksScreen(storage: storage),
                      ),
                    );
                    if (result is! Map) return;
                    final tab = result['tab'];
                    if (tab == 2) {
                      navigator.push(
                        MaterialPageRoute(
                          builder: (context) => HadithScreen(
                            storage: storage,
                            initialHadithNumber:
                                result['hadithNumber'] as int?,
                            initialBookId: result['bookId'] as String?,
                          ),
                        ),
                      );
                    } else if (tab == 1) {
                      navigator.push(
                        MaterialPageRoute(
                          builder: (context) =>
                              Scaffold(backgroundColor: Aya.ground, body: QuranScreen(storage: storage)),
                        ),
                      );
                    } else if (tab == 4) {
                      navigator.push(
                        MaterialPageRoute(
                          builder: (context) =>
                              Scaffold(backgroundColor: Aya.ground, body: AzkarScreen(storage: storage)),
                        ),
                      );
                    }
                  },
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.download_for_offline_outlined,
                  title: ar ? 'التحميلات' : 'Downloads',
                  onTap: () => _push(
                    context,
                    QuranDownloadScreen(storage: storage),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Aya.sectionGap),
            AyaEyebrow(ar ? 'العبادة' : 'Worship'),
            const SizedBox(height: 8),
            AyaGroup(
              children: [
                AyaRow(
                  flat: true,
                  icon: Icons.explore_outlined,
                  title: TranslationService.t('qibla'),
                  onTap: () => _push(
                    context,
                    QiblaScreen(storage: storage),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.track_changes,
                  title: ar ? 'متتبع الصلاة' : 'Prayer tracker',
                  onTap: () => _push(context, const PrayerTrackerScreen()),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.self_improvement,
                  title: ar ? 'تعليم الصلاة' : 'Prayer guide',
                  onTap: () => _push(context, const SalahGuideScreen()),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.calendar_month_outlined,
                  title: ar ? 'التقويم الهجري' : 'Hijri calendar',
                  onTap: () => onOpenPrayerTab(2),
                ),
              ],
            ),
            const SizedBox(height: Aya.sectionGap),
            AyaEyebrow(ar ? 'المكتبة' : 'Library'),
            const SizedBox(height: 8),
            AyaGroup(
              children: [
                AyaRow(
                  flat: true,
                  icon: Icons.history_edu_outlined,
                  title: ar ? 'قصص الأنبياء' : 'Stories of the prophets',
                  onTap: () => _push(
                    context,
                    ProphetsStoriesScreen(storage: storage),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.person_outline,
                  title: ar ? 'السيرة النبوية' : 'The prophetic sirah',
                  onTap: () => _push(
                    context,
                    SirahScreen(storage: storage),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.gavel_outlined,
                  title: ar ? 'الفقه الإسلامي' : 'Islamic fiqh',
                  onTap: () => _push(
                    context,
                    FiqhScreen(storage: storage),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Aya.sectionGap),
            AyaEyebrow(ar ? 'التطبيق' : 'The app'),
            const SizedBox(height: 8),
            AyaGroup(
              children: [
                AyaRow(
                  flat: true,
                  icon: Icons.settings_outlined,
                  title: ar ? 'الإعدادات' : 'Settings',
                  onTap: () => _push(
                    context,
                    SettingsScreen(
                      storage: storage,
                      onThemeChanged: onThemeChanged,
                    ),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.info_outline,
                  title: ar ? 'عن التطبيق' : 'About',
                  onTap: () => _push(context, const AboutScreen()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
