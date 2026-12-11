import 'package:flutter/material.dart';
import '../version.dart';
import '../theme/aya_design.dart';

/// About the app, written as the owner's page rather than a template.
///
/// Everything here is text and layout. No Quran text, no adhkar text, no
/// numbering and no reference is edited on this screen: the source lines name
/// the Complex's text and font and the translation, and the MIT credit for the
/// project this app is built on stays because the licence requires it.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  /// The app's features as a practising Muslim meets them through the day,
  /// grouped under short headings. One clear benefit per line, and nothing
  /// here that the code does not back.
  static const List<({String title, List<({IconData icon, String text})> items})>
      _groups = <({String title, List<({IconData icon, String text})> items})>[
    (
      title: 'القرآن',
      items: <({IconData icon, String text})>[
        (
          icon: Icons.menu_book_outlined,
          text: 'المصحف كاملًا برواية حفص عن عاصم، بخط مجمع الملك فهد، دون إنترنت',
        ),
        (
          icon: Icons.headphones_outlined,
          text: 'تلاوة صوتية تتابع الآية مع القارئ، وتحمل السور للاستماع بلا إنترنت',
        ),
        (
          icon: Icons.translate,
          text: 'تفسير الآية وترجمتها الإنجليزية في مكانها من القراءة',
        ),
        (
          icon: Icons.school_outlined,
          text: 'وضع التسميع: يخفي الآيات حتى تختبر حفظك',
        ),
        (
          icon: Icons.palette_outlined,
          text: 'أحكام التجويد ملوّنة داخل النص، تظهرها وتخفيها',
        ),
        (
          icon: Icons.search,
          text: 'بحث في أسماء السور وفي آيات القرآن',
        ),
        (
          icon: Icons.share_outlined,
          text: 'مشاركة الآية كصورة مرتّبة',
        ),
      ],
    ),
    (
      title: 'كل يوم',
      items: <({IconData icon, String text})>[
        (
          icon: Icons.notifications_active_outlined,
          text: 'مواقيت الصلاة والأذان، مع تنبيه قبل الأذان وإسكات بقلب الهاتف',
        ),
        (
          icon: Icons.wb_twilight,
          text: 'أذكار الصباح والمساء مع عدّاد لكل ذكر',
        ),
        (
          icon: Icons.radio_button_checked,
          text: 'مسبحة رقمية بأهداف وأعداد محفوظة',
        ),
        (
          icon: Icons.explore_outlined,
          text: 'اتجاه القبلة ببوصلة الجهاز',
        ),
        (
          icon: Icons.event_available_outlined,
          text: 'متتبع الصلاة: تسجّل صلواتك وتقرأ إحصاءاتك',
        ),
      ],
    ),
    (
      title: 'في أوقاتها',
      items: <({IconData icon, String text})>[
        (
          icon: Icons.bedtime_outlined,
          text: 'أذكار النوم والاستيقاظ',
        ),
        (
          icon: Icons.mosque_outlined,
          text: 'أذكار قبل الصلاة وفيها وبعد السلام',
        ),
        (
          icon: Icons.self_improvement,
          text: 'أذكار الهم والكرب، والتوبة والاستغفار',
        ),
        (
          icon: Icons.healing_outlined,
          text: 'الرقية والحفظ، وأذكار المرض والعيادة',
        ),
        (
          icon: Icons.nights_stay_outlined,
          text: 'أدعية رمضان والمطر، والدعاء للمتوفين وزيارة المقابر',
        ),
        (
          icon: Icons.auto_awesome_outlined,
          text: 'أسماء الله الحسنى، وأذكارك الخاصة التي تضيفها بنفسك',
        ),
      ],
    ),
    (
      title: 'معرفة',
      items: <({IconData icon, String text})>[
        (
          icon: Icons.history_edu_outlined,
          text: 'السيرة النبوية وقصص الأنبياء، كتبها كاملة تقرأها دون إنترنت',
        ),
        (
          icon: Icons.menu_book_outlined,
          text: 'الفقه: تعليم الصلاة والوضوء، وسجود السهو، وحاسبة الزكاة',
        ),
      ],
    ),
    (
      title: 'وأيضًا',
      items: <({IconData icon, String text})>[
        (
          icon: Icons.widgets_outlined,
          text: 'ثماني أدوات للشاشة الرئيسية: المواقيت، آية اليوم، الذكر، وغيرها',
        ),
        (
          icon: Icons.calendar_month_outlined,
          text: 'التقويم الهجري',
        ),
        (
          icon: Icons.dark_mode_outlined,
          text: 'وضعان للشاشة: نهاري وليلي',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'حول التطبيق',
          style: Aya.kufi(17, weight: 700, color: theme.appBarTheme.foregroundColor),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // ── The app itself ──
            Center(
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Aya.gold.withValues(alpha: 0.12),
                  border: Border.all(color: Aya.gold.withValues(alpha: 0.35)),
                ),
                // The launcher icon's own mosque, so the app matches itself.
                child: Image.asset(
                  'assets/images/mosque_mark.png',
                  width: 56,
                  height: 56,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                'تطبيق الندى',
                style: Aya.kufi(26, weight: 700, color: Aya.textPrimary),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                'الإصدار $appVersion',
                style: Aya.sans(13, weight: 400, color: Aya.textTertiary),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'مجاني • بلا إعلانات • يعمل دون إنترنت',
                style: Aya.sans(12.5, weight: 500, color: Aya.goldMid),
              ),
            ),
            const SizedBox(height: 22),

            // ── The owner's word ──
            _panel(
              theme,
              child: Text(
                'الندى رفيقك في يومك: القرآن الكريم، والأذكار، ومواقيت الصلاة، '
                'والأذان. يعمل دون إنترنت، ولا إعلانات فيه ولا مقابل. '
                'أسأل الله أن ينفعك به، وأن يجعله صدقة جارية على روح أبي، '
                'وعلى جميع أموات المسلمين.',
                textAlign: TextAlign.center,
                style: Aya.sans(14.5, weight: 400, color: Aya.textPrimary)
                    .copyWith(height: 1.9),
              ),
            ),

            const SizedBox(height: 26),
            _sectionHeader(theme, 'الميزات'),
            for (final ({String title, List<({IconData icon, String text})> items})
                group in _groups) ...<Widget>[
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.only(right: 2, bottom: 8),
                child: Text(
                  group.title,
                  style: Aya.kufi(13.5, weight: 600, color: Aya.goldMid),
                ),
              ),
              _panel(
                theme,
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < group.items.length; i++) ...<Widget>[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, color: Aya.hairline),
                      _featureRow(
                        theme,
                        group.items[i].icon,
                        group.items[i].text,
                      ),
                    ],
                  ],
                ),
              ),
            ],

            const SizedBox(height: 26),
            _sectionHeader(theme, 'المطور'),
            const SizedBox(height: 10),
            _panel(
              theme,
              child: Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Aya.gold.withValues(alpha: 0.12),
                    ),
                    child: Icon(Icons.person_outline, color: Aya.gold, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'محمد سعد',
                          style: Aya.kufi(15, weight: 700, color: Aya.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'صُنع هذا التطبيق صدقةً جارية على روح والده، '
                          'وعلى جميع أموات المسلمين.',
                          style: Aya.sans(12.5, weight: 400, color: Aya.textSecondary)
                              .copyWith(height: 1.7),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 26),
            _sectionHeader(theme, 'المصادر'),
            const SizedBox(height: 10),
            _panel(
              theme,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _sourceLine(
                    theme,
                    'النص القرآني',
                    'نص مصحف المدينة، برواية حفص عن عاصم، من مجمع الملك فهد '
                    'لطباعة المصحف الشريف.',
                  ),
                  _sourceLine(
                    theme,
                    'الخط',
                    'خط مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC Hafs V30)، '
                    'وجميع الحقوق محفوظة لأصحابه.',
                  ),
                  _sourceLine(
                    theme,
                    'الترجمة الإنجليزية',
                    'صحيح إنترناشيونال (Sahih International).',
                  ),
                  _sourceLine(
                    theme,
                    'المشروع الأصلي',
                    'بُني هذا التطبيق على مشروع Aya مفتوح المصدر، برخصة MIT، '
                    'وحقوقه محفوظة لأصحابه.',
                    last: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
            Center(
              child: Text(
                'جميع الحقوق محفوظة © ٢٠٢٦',
                style: Aya.sans(12, weight: 400, color: Aya.textTertiary),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                // A verse, so it belongs on the mushaf face. It carries only
                // U+0670, which du'a text carries too, so the codepoint
                // predicate cannot tell it apart; the site names the face.
                style: Aya.quran(TextStyle(fontSize: 18, color: Aya.gold)),
              ),
            ),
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
        style: Aya.kufi(16, weight: 700, color: Aya.textPrimary),
      ),
    );
  }

  /// One surface for every block on the page: same fill, radius and hairline,
  /// so the screen reads as one design instead of a pile of cards.
  Widget _panel(
    ThemeData theme, {
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(18),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Aya.panelTop,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Aya.hairline),
      ),
      child: child,
    );
  }

  Widget _featureRow(ThemeData theme, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Aya.gold.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: Aya.goldMid, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Aya.sans(13.5, weight: 400, color: Aya.textPrimary)
                  .copyWith(height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sourceLine(ThemeData theme, String label, String value,
      {bool last = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: Aya.kufi(12.5, weight: 600, color: Aya.goldMid),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Aya.sans(13, weight: 400, color: Aya.textSecondary)
                .copyWith(height: 1.7),
          ),
        ],
      ),
    );
  }
}
