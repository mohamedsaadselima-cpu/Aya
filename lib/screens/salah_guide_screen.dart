import 'package:flutter/material.dart';
import '../services/azkar_data.dart';
import '../services/translation_service.dart';

/// Guided prayer mode: walks through the prayer in order, one step per page,
/// showing what is said at each step with its source.
///
/// The text comes from [AzkarData.salahSteps], which references the same
/// AzkarItem objects used by the ordinary azkar lists, so the two stay in sync.
class SalahGuideScreen extends StatefulWidget {
  const SalahGuideScreen({super.key});

  @override
  State<SalahGuideScreen> createState() => _SalahGuideScreenState();
}

class _SalahGuideScreenState extends State<SalahGuideScreen> {
  static const Color _gold = Color(0xFFE5C158);

  final PageController _pageController = PageController();
  int _index = 0;

  List<SalahStep> get _steps => AzkarData.salahSteps;
  bool get _isArabic => TranslationService.isArabic;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= _steps.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = _steps.length;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _isArabic ? "وضع الصلاة" : "Prayer Mode",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_index + 1) / total,
                  minHeight: 6,
                  backgroundColor: theme.cardColor,
                  valueColor: const AlwaysStoppedAnimation<Color>(_gold),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  "${_index + 1} / $total",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.bodyMedium?.color?.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                itemCount: total,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) =>
                    _buildStep(_steps[index], theme),
              ),
            ),
            _buildControls(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(SalahStep step, ThemeData theme) {
    final direction = _isArabic ? TextDirection.rtl : TextDirection.ltr;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          _isArabic ? step.title : step.titleEn,
          textDirection: direction,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _gold,
          ),
        ),
        if (step.note.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            _isArabic ? step.note : step.noteEn,
            textDirection: direction,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
            ),
          ),
        ],
        const SizedBox(height: 16),
        for (final item in step.items) _buildItemCard(item, theme),
      ],
    );
  }

  Widget _buildItemCard(AzkarItem item, ThemeData theme) {
    return Card(
      color: theme.cardColor,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                item.arabic,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 22,
                  height: 1.8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (item.transliteration.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                item.transliteration,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                  color: theme.textTheme.bodyMedium?.color?.withValues(
                    alpha: 0.6,
                  ),
                ),
              ),
            ],
            if (item.translation.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                item.translation,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: theme.textTheme.bodyMedium?.color?.withValues(
                    alpha: 0.8,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              "${_isArabic ? 'المصدر' : 'Source'}: ${item.reference}",
              style: TextStyle(
                fontSize: 10,
                color: theme.textTheme.bodyMedium?.color?.withValues(
                  alpha: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls(ThemeData theme) {
    final isFirst = _index == 0;
    final isLast = _index == _steps.length - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: isFirst ? null : () => _goTo(_index - 1),
              style: OutlinedButton.styleFrom(
                foregroundColor: _gold,
                side: BorderSide(color: _gold.withValues(alpha: 0.4)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(_isArabic ? "السابق" : "Previous"),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                if (isLast) {
                  Navigator.of(context).pop();
                } else {
                  _goTo(_index + 1);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                isLast
                    ? (_isArabic ? "تم" : "Done")
                    : (_isArabic ? "التالي" : "Next"),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
