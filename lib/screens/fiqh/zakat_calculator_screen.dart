import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../theme/aya_design.dart';

class ZakatCalculatorScreen extends StatefulWidget {
  final bool? isEnglish;
  const ZakatCalculatorScreen({super.key, this.isEnglish});

  @override
  State<ZakatCalculatorScreen> createState() => _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends State<ZakatCalculatorScreen> {
  final _cashController = TextEditingController();
  final _goldGramsController = TextEditingController();
  final _goldPriceController = TextEditingController();
  final _silverGramsController = TextEditingController();
  final _silverPriceController = TextEditingController();
  final _merchandiseController = TextEditingController();
  final _debtsController = TextEditingController();

  int _selectedGoldKarat = 24; // 24, 21, 18

  /// Which karat the Nisab itself is measured in. At 24k the Nisab is 85g of pure
  /// gold. At 21k two accredited positions exist, so the user picks one and each
  /// number is labelled with whose position it is.
  int _nisabKarat = 24;
  bool _useJumhur21 = false;
  late bool _isEnglish;

  @override
  void initState() {
    super.initState();
    _isEnglish = widget.isEnglish ?? false;
  }

  void _toggleLanguage() {
    HapticFeedback.lightImpact();
    setState(() {
      _isEnglish = !_isEnglish;
    });
  }

  @override
  void dispose() {
    _cashController.dispose();
    _goldGramsController.dispose();
    _goldPriceController.dispose();
    _silverGramsController.dispose();
    _silverPriceController.dispose();
    _merchandiseController.dispose();
    _debtsController.dispose();
    super.dispose();
  }

  double _parse(TextEditingController controller) {
    final text = controller.text.replaceAll(',', '').trim();
    return double.tryParse(text) ?? 0.0;
  }

  double get _goldValue {
    final grams = _parse(_goldGramsController);
    final price24k = _parse(_goldPriceController);
    final purityMultiplier = _selectedGoldKarat / 24.0;
    return grams * price24k * purityMultiplier;
  }

  double get _silverValue {
    final grams = _parse(_silverGramsController);
    final price = _parse(_silverPriceController);
    return grams * price;
  }

  double get _netWealth {
    final cash = _parse(_cashController);
    final merchandise = _parse(_merchandiseController);
    final debts = _parse(_debtsController);
    final total = cash + _goldValue + _silverValue + merchandise - debts;
    return total > 0 ? total : 0.0;
  }

  /// True when the silver Nisab is the one in force. Zakah on cash and trade
  /// goods is measured against the lower of the two Nisabs: at any ordinary
  /// gold-to-silver price ratio the gold Nisab comes out about twelve times
  /// the silver one, so testing against gold alone tells a person whose cash
  /// sits between the two that no Zakah is due.
  /// Grams of gold that make the Nisab at the chosen karat.
  /// 24k: 85g of pure gold (the jumhur position).
  /// 21k: دار الإفتاء المصرية says 85g of 21k (fatwa 11717 of 1984 and 11653 of
  /// 2007); قول الجمهور says 97.14g of 21k, which is the same 85g of 24k restated
  /// (dar-alifta fatwa 21692). The gram figures are those published by صندوق
  /// الزكاة الإماراتي (zakatfund.gov.ae).
  double get _goldNisabGrams {
    if (_nisabKarat == 24) return 85.0;
    return _useJumhur21 ? 97.14 : 85.0;
  }

  String get _goldNisabLabelAr {
    if (_nisabKarat == 24) return '85غ ذهب عيار 24 (قول الجمهور)';
    return _useJumhur21
        ? '97.14غ ذهب عيار 21 (قول الجمهور)'
        : '85غ ذهب عيار 21 (دار الإفتاء المصرية)';
  }

  String get _goldNisabLabelEn {
    if (_nisabKarat == 24) return '85g 24k gold (jumhur)';
    return _useJumhur21
        ? '97.14g 21k gold (jumhur)'
        : '85g 21k gold (Dar al-Ifta al-Misriyyah)';
  }

  bool get _isUsingSilverNisab {
    final goldPrice = _parse(_goldPriceController);
    final silverPrice = _parse(_silverPriceController);
    if (silverPrice <= 0) return false;
    if (goldPrice <= 0) return true;
    return 595.0 * silverPrice < _goldNisabGrams * goldPrice;
  }

  double get _nisabThreshold {
    final goldPrice = _parse(_goldPriceController);
    final silverPrice = _parse(_silverPriceController);
    final thresholds = <double>[
      if (goldPrice > 0) _goldNisabGrams * goldPrice, // at the chosen karat
      if (silverPrice > 0) 595.0 * silverPrice, // 595 g of pure silver
    ];
    if (thresholds.isEmpty) return 0.0;
    return thresholds.reduce((a, b) => a < b ? a : b);
  }

  bool get _isNisabReached {
    // Never declare Nisab reached when no Gold or Silver reference price has been entered.
    if (_nisabThreshold <= 0) return false;
    return _netWealth >= _nisabThreshold;
  }

  double get _zakatAmount {
    if (!_isNisabReached) return 0.0;
    return _netWealth * 0.025; // 2.5%
  }

  void _shareSummary(bool isArabic) {
    final String summary = isArabic
        ? '''
حساب الزكاة الشرعية (تطبيق الندى):
----------------------------------
صافي الأموال الخاضعة للزكاة: ${_netWealth.toStringAsFixed(2)}
قيمة النصاب الشرعي: ${_nisabThreshold > 0 ? _nisabThreshold.toStringAsFixed(2) : 'غير محدد'}
حالة النصاب: ${_isNisabReached ? 'بلغ النصاب الشرعي' : 'دون النصاب'}
مقدار الزكاة الواجبة (2.5%): ${_zakatAmount.toStringAsFixed(2)}
----------------------------------
﴿وَأَقِيمُوا الصَّلَاةَ وَآتُوا الزَّكَاةَ﴾
تم الحساب عبر تطبيق الندى
'''
        : '''
Zakah Calculation Summary (Al Nada App):
----------------------------------
Net Zakah-Eligible Wealth: ${_netWealth.toStringAsFixed(2)}
Nisab Threshold: ${_nisabThreshold > 0 ? _nisabThreshold.toStringAsFixed(2) : 'Not specified'}
Status: ${_isNisabReached ? 'Nisab Reached' : 'Below Nisab'}
Zakah Due (2.5%): ${_zakatAmount.toStringAsFixed(2)}
----------------------------------
"And establish prayer and give Zakah" (Quran 2:43)
Calculated via Al Nada App
''';
    SharePlus.instance.share(
      ShareParams(text: summary),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = !_isEnglish;

    return Directionality(
      textDirection: _isEnglish ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            isArabic ? 'حاسبة الزكاة الذكية' : 'Smart Zakah Calculator',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Aya.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Aya.gold.withValues(alpha: 0.6),
                  ),
                ),
                child: Text(
                  _isEnglish ? 'EN' : 'عربي',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Aya.gold,
                  ),
                ),
              ),
              tooltip: _isEnglish ? 'Switch to Arabic (عربي)' : 'Switch to English (EN)',
              onPressed: _toggleLanguage,
            ),
            IconButton(
              icon: const Icon(Icons.share_outlined),
              tooltip: isArabic ? 'مشاركة الحساب' : 'Share calculation',
              onPressed: () => _shareSummary(isArabic),
            ),
          ],
        ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner Result Card
            _buildResultCard(theme, isArabic),
            const SizedBox(height: 20),

            // Cash Section
            _buildSectionCard(
              theme: theme,
              title: isArabic ? '1. السيولة والأموال النقدية' : '1. Cash & Bank Balances',
              icon: Icons.account_balance_wallet_outlined,
              children: [
                _buildNumberField(
                  controller: _cashController,
                  label: isArabic
                      ? 'السيولة النقدية والودائع البنكية'
                      : 'Cash on hand, bank accounts & savings',
                  theme: theme,
                  isArabic: isArabic,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Gold Section
            _buildSectionCard(
              theme: theme,
              title: isArabic ? '2. الذهب المدخر' : '2. Gold (Savings & Investment)',
              icon: Icons.diamond_outlined,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      isArabic ? 'العيار:' : 'Karat:',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 12),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 24, label: Text('24k')),
                        ButtonSegment(value: 21, label: Text('21k')),
                        ButtonSegment(value: 18, label: Text('18k')),
                      ],
                      selected: {_selectedGoldKarat},
                      onSelectionChanged: (val) {
                        setState(() {
                          _selectedGoldKarat = val.first;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildNumberField(
                        controller: _goldGramsController,
                        label: isArabic ? 'الوزن (غرام)' : 'Weight (Grams)',
                        theme: theme,
                        isArabic: isArabic,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildNumberField(
                        controller: _goldPriceController,
                        label: isArabic ? 'سعر غرام الذهب (عيار 24)' : 'Gold Price / g (24k)',
                        theme: theme,
                        isArabic: isArabic,
                      ),
                    ),
                  ],
                ),
                if (_goldValue > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    isArabic
                        ? 'القيمة التقديرية للذهب: ${_goldValue.toStringAsFixed(2)}'
                        : 'Gold Value: ${_goldValue.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Silver Section
            _buildSectionCard(
              theme: theme,
              title: isArabic ? '3. الفضة' : '3. Silver',
              icon: Icons.auto_awesome,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildNumberField(
                        controller: _silverGramsController,
                        label: isArabic ? 'الوزن (غرام)' : 'Weight (Grams)',
                        theme: theme,
                        isArabic: isArabic,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildNumberField(
                        controller: _silverPriceController,
                        label: isArabic ? 'سعر غرام الفضة' : 'Silver Price / g',
                        theme: theme,
                        isArabic: isArabic,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Trade & Debts Section
            _buildSectionCard(
              theme: theme,
              title: isArabic ? '4. عروض التجارة والخصومات' : '4. Merchandise & Deductions',
              icon: Icons.storefront_outlined,
              children: [
                _buildNumberField(
                  controller: _merchandiseController,
                  label: isArabic
                      ? 'قيمة بضائع التجارة المعروضة للبيع'
                      : 'Business inventory & merchandise value',
                  theme: theme,
                  isArabic: isArabic,
                ),
                const SizedBox(height: 12),
                _buildNumberField(
                  controller: _debtsController,
                  label: isArabic
                      ? 'الديون الحالة المستحقة عليك (تُخصم)'
                      : 'Immediate debts/liabilities due (deducted)',
                  theme: theme,
                  isArabic: isArabic,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Clarification Note
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Aya.gold,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isArabic
                          ? 'تنبيه شرعي: تجب الزكاة بنسبة 2.5% إذا بلغ صافي المال قيمة نصاب الذهب (85 غراماً عيار 24، أو 85 غراماً عيار 21 عند دار الإفتاء المصرية، أو 97.14 غراماً عيار 21 عند الجمهور) أو الفضة (595 غراماً)، ومضت عليه سنة قمرية كاملة (الحول). والنصاب في الكتاب: «عشرون مثقالاً من الذهب» و«خمس أواق» من الفضة.'
                          : 'Sharia Note: Zakah of 2.5% becomes obligatory if your net wealth reaches the gold Nisab (85g of 24k, or 85g of 21k per Dar al-Ifta al-Misriyyah, or 97.14g of 21k per the jumhur) or the silver Nisab (595g), and a full lunar year has passed. The book states the Nisab as «twenty mithqals of gold» and «five awaq of silver».',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: Aya.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildResultCard(ThemeData theme, bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isNisabReached && _zakatAmount > 0
              ? [Aya.goldMid, Aya.panelBottom]
              : [Aya.panelTop, Aya.panelTop],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Aya.ground.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  isArabic
                      ? 'مقدار الزكاة الواجبة (2.5%):'
                      : 'Obligatory Zakah (2.5%):',
                  style: const TextStyle(
                    color: Aya.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _isNisabReached && _netWealth > 0
                      ? Aya.gold
                      : Aya.hairline,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _nisabThreshold <= 0 && _netWealth > 0
                      ? (isArabic ? 'أدخل سعر الذهب/الفضة' : 'Enter Gold/Silver Price')
                      : (_isNisabReached && _netWealth > 0
                          ? (isArabic ? 'بلغ النصاب' : 'Nisab Reached')
                          : (isArabic ? 'دون النصاب' : 'Below Nisab')),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _isNisabReached && _netWealth > 0
                        ? Aya.ground
                        : Aya.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _zakatAmount.toStringAsFixed(2),
            style: const TextStyle(
              color: Aya.gold,
              fontSize: 34,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,  // latin-only: an amount
            ),
          ),
          if (_nisabThreshold <= 0 && _netWealth > 0) ...[
            const SizedBox(height: 6),
            Text(
              isArabic
                  ? 'ملاحظة: أدخل سعر غرام الذهب (عيار 24) أو الفضة لتحديد النصاب بدقة.'
                  : 'Note: Enter the 24k gold or silver price per gram to calculate the Nisab threshold.',
              style: const TextStyle(color: Aya.goldMid, fontSize: 12),
            ),
          ],
          const Divider(color: Aya.hairline, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  isArabic ? 'صافي المال الخاضع للزكاة:' : 'Net Zakah Wealth:',
                  style: const TextStyle(color: Aya.textSecondary, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _netWealth.toStringAsFixed(2),
                style: const TextStyle(
                  color: Aya.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isArabic ? 'عيار نصاب الذهب:' : 'Gold Nisab karat:',
            style: const TextStyle(color: Aya.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final karat in const [24, 21])
                ChoiceChip(
                  label: Text(
                    isArabic ? 'عيار $karat' : '$karat k',
                    style: const TextStyle(fontSize: 12),
                  ),
                  selected: _nisabKarat == karat,
                  onSelected: (_) => setState(() {
                    _nisabKarat = karat;
                    if (karat == 24) _useJumhur21 = false;
                  }),
                ),
            ],
          ),
          if (_nisabKarat == 21) ...[
            const SizedBox(height: 6),
            _NisabPositionOption(
              selected: !_useJumhur21,
              titleAr: 'دار الإفتاء المصرية: 85غ عيار 21',
              titleEn: 'Dar al-Ifta al-Misriyyah: 85g of 21k',
              subtitleAr: 'فتوى 11717 لسنة 1984 وفتوى 11653 لسنة 2007.',
              subtitleEn: 'Fatwa 11717 of 1984 and fatwa 11653 of 2007.',
              onTap: () => setState(() => _useJumhur21 = false),
            ),
            const SizedBox(height: 6),
            _NisabPositionOption(
              selected: _useJumhur21,
              titleAr: 'قول الجمهور: 97.14غ عيار 21',
              titleEn: 'Jumhur position: 97.14g of 21k',
              subtitleAr:
                  'وهي 85غ من عيار 24 معادلةً إلى عيار 21 (فتوى دار الإفتاء 21692 في 11 أغسطس 2024).',
              subtitleEn:
                  'The same 85g of 24k restated at 21k (Dar al-Ifta fatwa 21692, 11 August 2024).',
              onTap: () => setState(() => _useJumhur21 = true),
            ),
            const SizedBox(height: 4),
            Text(
              isArabic
                  ? 'الأرقام بالغرامات منشورة في صندوق الزكاة الإماراتي (zakatfund.gov.ae)، وصياغة قول الجمهور في فتوى دار الإفتاء المصرية 21692.'
                  : 'The gram figures are those published by the UAE Zakat Fund (zakatfund.gov.ae); the jumhur wording is from Dar al-Ifta fatwa 21692.',
              style: const TextStyle(color: Aya.textSecondary, fontSize: 11, height: 1.4),
            ),
          ],
          if (_nisabThreshold > 0) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    _isUsingSilverNisab
                        ? (isArabic ? 'قيمة النصاب (595غ فضة):' : 'Nisab (595g Silver):')
                        : (isArabic
                            ? 'قيمة النصاب (${_goldNisabLabelAr}):'
                            : 'Nisab (${_goldNisabLabelEn}):'),
                    style: const TextStyle(color: Aya.textSecondary, fontSize: 13),
                  ),
                ),
                Text(
                  _nisabThreshold.toStringAsFixed(2),
                  style: const TextStyle(
                    color: Aya.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required ThemeData theme,
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Aya.gold, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildNumberField({
    required TextEditingController controller,
    required String label,
    required ThemeData theme,
    required bool isArabic,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          fontSize: 13,
          color: Aya.textSecondary,
        ),
        filled: true,
        fillColor: theme.colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
        ),
      ),
    );
  }
}

/// One labelled Nisab position at 21k, so the reader always sees whose number
/// they are measuring their wealth against.
class _NisabPositionOption extends StatelessWidget {
  final bool selected;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final VoidCallback onTap;

  const _NisabPositionOption({
    required this.selected,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Aya.gold.withAlpha(24) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? Aya.gold.withAlpha(150) : Aya.hairline,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? Aya.gold : Aya.textSecondary,
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? titleAr : titleEn,
                    style: const TextStyle(
                      color: Aya.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isArabic ? subtitleAr : subtitleEn,
                    style: const TextStyle(
                      color: Aya.textSecondary,
                      fontSize: 11,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
