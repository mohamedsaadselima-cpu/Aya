import 'package:flutter/material.dart';

import '../services/storage_service.dart';
import '../theme/aya_design.dart';
import 'about_screen.dart';
import 'azkar_screen.dart';
import 'bookmarks_screen.dart';
import 'fiqh/fiqh_screen.dart';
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
              child: Text('المزيد', style: Aya.screenTitle),
            ),
            const SizedBox(height: 20),
            AyaEyebrow('القرآن والذكر'),
            const SizedBox(height: 8),
            AyaGroup(
              children: [
                AyaRow(
                  flat: true,
                  icon: Icons.menu_book_outlined,
                  title: 'القرآن',
                  onTap: () => _push(
                    context,
                    Scaffold(backgroundColor: Aya.ground, body: QuranScreen(storage: storage)),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.auto_awesome_outlined,
                  title: 'الأذكار والأدعية',
                  onTap: () => _push(
                    context,
                    Scaffold(backgroundColor: Aya.ground, body: AzkarScreen(storage: storage)),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.bookmark_border,
                  title: 'العلامات المرجعية',
                  onTap: () => _push(
                    context,
                    BookmarksScreen(storage: storage),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.download_for_offline_outlined,
                  title: 'التحميلات',
                  onTap: () => _push(
                    context,
                    QuranDownloadScreen(storage: storage),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Aya.sectionGap),
            AyaEyebrow('العبادة'),
            const SizedBox(height: 8),
            AyaGroup(
              children: [
                AyaRow(
                  flat: true,
                  icon: Icons.explore_outlined,
                  title: 'القبلة',
                  onTap: () => _push(
                    context,
                    QiblaScreen(storage: storage),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.track_changes,
                  title: 'متتبع الصلاة',
                  onTap: () => _push(context, const PrayerTrackerScreen()),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.self_improvement,
                  title: 'تعليم الصلاة',
                  onTap: () => _push(context, const SalahGuideScreen()),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.calendar_month_outlined,
                  title: 'التقويم الهجري',
                  onTap: () => onOpenPrayerTab(2),
                ),
              ],
            ),
            const SizedBox(height: Aya.sectionGap),
            AyaEyebrow('المكتبة'),
            const SizedBox(height: 8),
            AyaGroup(
              children: [
                AyaRow(
                  flat: true,
                  icon: Icons.history_edu_outlined,
                  title: 'قصص الأنبياء',
                  onTap: () => _push(
                    context,
                    ProphetsStoriesScreen(storage: storage),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.person_outline,
                  title: 'السيرة النبوية',
                  onTap: () => _push(
                    context,
                    SirahScreen(storage: storage),
                  ),
                ),
                AyaRow(
                  flat: true,
                  icon: Icons.gavel_outlined,
                  title: 'الفقه الإسلامي',
                  onTap: () => _push(
                    context,
                    FiqhScreen(storage: storage),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Aya.sectionGap),
            AyaEyebrow('التطبيق'),
            const SizedBox(height: 8),
            AyaGroup(
              children: [
                AyaRow(
                  flat: true,
                  icon: Icons.settings_outlined,
                  title: 'الإعدادات',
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
                  title: 'عن التطبيق',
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
