import 'package:flutter/material.dart';
import '../version.dart';
import '../theme/aya_design.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = true;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          "حول التطبيق",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
              ),
              child: const Icon(Icons.mosque, size: 80, color: Aya.gold),
            ),
            const SizedBox(height: 24),
            Text(
              "تطبيق الندى",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "الإصدار $appVersion",
              style: TextStyle(
                fontSize: 16,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
            const SizedBox(height: 32),
            Card(
              color: theme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  "تم تطوير هذا التطبيق كصدقة جارية، ليرافقك في رحلتك الإيمانية مع القرآن الكريم والأذكار اليومية ومواقيت الصلاة.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _sectionHeader(theme, "الميزات"),
            const SizedBox(height: 12),
            _featureCard(
              theme,
              Icons.wifi_off,
              "يعمل بالكامل بدون إنترنت — قرآن، أذكار، مواقيت، أذان",
            ),
            _featureCard(
              theme,
              Icons.menu_book,
              "نص المصحف برواية حفص عن عاصم مع تلاوات من أكثر من ١٩ قارئاً",
            ),
            _featureCard(
              theme,
              Icons.history_edu,
              "السيرة النبوية وقصص الأنبياء",
            ),
            _featureCard(
              theme,
              Icons.access_alarm,
              "أذان دقيق مع تنبيه قبل الأذان وتذكيرات ذكية",
            ),
            _featureCard(
              theme,
              Icons.widgets,
              "٨ أدوات للشاشة الرئيسية — مواقيت، آية اليوم، ذكر، وغيرها",
            ),

            const SizedBox(height: 32),
            _sectionHeader(theme, "المطور"),
            const SizedBox(height: 12),
            Card(
              color: theme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                        child: Icon(Icons.person, color: theme.colorScheme.primary),
                      ),
                      title: const Text(
                        "محمد سعد",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        "تم التطوير بواسطة محمد سعد — التطبيق صدقة جارية على روح أبي وجميع أموات المسلمين",
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            _sectionHeader(theme, "المصادر"),
            const SizedBox(height: 12),
            Card(
              color: theme.cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sourceLine(
                      theme,
                      "النص القرآني (حفص)",
                      "مجمع الملك فهد لطباعة المصحف الشريف",
                    ),
                    _sourceLine(
                      theme,
                      "الخط",
                      "خط مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC Hafs V30)، جميع الحقوق محفوظة",
                    ),
                    _sourceLine(
                      theme,
                      "الترجمة الإنجليزية",
                      "صحيح إنترناشيونال (Sahih International)",
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
            Text(
              "جميع الحقوق محفوظة © ٢٠٢٦",
              style: TextStyle(
                color: Aya.textTertiary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
              // A verse, so it belongs on the mushaf face. It carries only
              // U+0670, which du'a text carries too, so the codepoint
              // predicate cannot tell it apart; the site names the face.
              style: Aya.quran(
                TextStyle(
                  fontSize: 18,
                  color: Aya.gold.withValues(alpha: 0.6),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(ThemeData theme, String title) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: theme.textTheme.bodyLarge?.color,
        ),
      ),
    );
  }

  Widget _sourceLine(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Aya.goldMid,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureCard(ThemeData theme, IconData icon, String text) {
    return Card(
      color: theme.cardColor,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Aya.gold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Aya.gold, size: 20),
        ),
        title: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            color: theme.textTheme.bodyLarge?.color,
          ),
        ),
      ),
    );
  }

}
