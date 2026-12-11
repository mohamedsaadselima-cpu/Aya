import 'package:flutter/material.dart';

import '../../services/azkar_data.dart';
import '../../theme/aya_design.dart';
import '../../utils/arabic_reference.dart';
import '../salah_guide_screen.dart';

/// The salah coach: one step of one prayer per screen.
///
/// The steps and the name both come from the caller, so the same screen walks
/// the fard prayer or any other prayer the data holds, and its counter is that
/// list's own length. No text is authored here: every title, dhikr, note and
/// source line is the data's own, shown in the order the data gives them, and a
/// field that is empty renders nothing at all rather than a placeholder.
class SalahCoachScreen extends StatefulWidget {
  /// The steps this coach walks, in order. Never empty.
  final List<SalahStep> steps;

  /// The screen's own name, in Arabic and in English.
  final String title;
  final String titleEn;

  final bool? isEnglish;

  const SalahCoachScreen({
    super.key,
    required this.steps,
    required this.title,
    required this.titleEn,
    this.isEnglish,
  }) : assert(steps.length > 0, 'a coach with no steps has nothing to walk');

  @override
  State<SalahCoachScreen> createState() => _SalahCoachScreenState();
}

class _SalahCoachScreenState extends State<SalahCoachScreen> {
  List<SalahStep> get _steps => widget.steps;

  static const String _western = '0123456789';
  static const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

  late bool _isEnglish;

  /// The step on screen, or [_steps].length once the last one has been passed.
  int _index = 0;

  /// Whether the schools-differ note is open on the current step. Reset on
  /// every move, so a note never carries over to the next position.
  bool _diffOpen = false;

  bool get _isArabic => !_isEnglish;
  bool get _isDone => _index >= _steps.length;

  @override
  void initState() {
    super.initState();
    _isEnglish = widget.isEnglish ?? false;
  }

  /// Arabic-Indic digits when the screen is Arabic.
  ///
  /// The screen's language is its own, so this does not lean on the app-wide
  /// locale the way [localizeReference] does.
  String _digits(String value) {
    if (!_isArabic) return value;
    final buffer = StringBuffer();
    for (final char in value.split('')) {
      final position = _western.indexOf(char);
      buffer.write(position >= 0 ? _arabicDigits[position] : char);
    }
    return buffer.toString();
  }

  void _next() {
    if (_isDone) return;
    setState(() {
      _index += 1;
      _diffOpen = false;
    });
  }

  void _back() {
    if (_index == 0) return;
    setState(() {
      _index -= 1;
      _diffOpen = false;
    });
  }

  void _restart() {
    setState(() {
      _index = 0;
      _diffOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Directionality(
      textDirection: _isEnglish ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            _isArabic ? widget.title : _localised(widget.titleEn, widget.title),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _isDone ? _buildDone(theme) : _buildStep(theme),
              ),
              _buildBar(theme),
            ],
          ),
        ),
      ),
    );
  }

  /// A reader outside Arabic must never meet a blank card. Where a step has
  /// no English wording yet, the Arabic wording is shown instead of nothing:
  /// a card that says something is usable, an empty one is not. Every field
  /// the coach prints goes through here, so the next half-translated step
  /// cannot open the same hole.
  String _localised(String english, String arabic) =>
      english.trim().isEmpty ? arabic : english;

  Widget _buildStep(ThemeData theme) {
    final step = _steps[_index];
    final title = _isArabic ? step.title : _localised(step.titleEn, step.title);
    final note = _isArabic ? step.note : _localised(step.noteEn, step.note);
    final body = _isArabic ? step.body : _localised(step.bodyEn, step.body);
    final diff = _isArabic ? step.diff : _localised(step.diffEn, step.diff);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Aya.gold.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: Aya.gold.withValues(alpha: 0.5)),
              ),
              child: Text(
                _digits('${_index + 1} / ${_steps.length}'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Aya.gold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: (_index + 1) / _steps.length,
            minHeight: 4,
            backgroundColor: Aya.hairline,
            valueColor: AlwaysStoppedAnimation<Color>(Aya.gold),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Aya.gold,
          ),
        ),
        if (step.items.isNotEmpty)
          ...step.items.map((item) => _buildItem(item, theme)),
        if (body.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            body,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.6,
              color: Aya.textSecondary,
            ),
          ),
        ],
        if (note.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            note,
            style: TextStyle(
              fontSize: 14,
              height: 1.65,
              color: Aya.textSecondary,
            ),
          ),
        ],
        if (diff.isNotEmpty) _buildDiff(diff),
        if (step.source.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            '${_isArabic ? 'المصدر' : 'Source'}: '
            '${localizeReference(step.source)}',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: Aya.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  /// The one line where the four schools differ, kept shut by default.
  ///
  /// A person learning to pray should not meet a fiqh comparison mid-step, but
  /// leaving it out would present one school's way as the only way, so it sits
  /// here as one quiet row that opens on tap.
  Widget _buildDiff(String diff) {
    return Padding(
      padding: EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: Key('coach-diff'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _diffOpen = !_diffOpen),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Row(
                children: [
                  Icon(
                    _diffOpen ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                    color: Aya.textTertiary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _isArabic
                          ? 'ملاحظة: موضع الخلاف بين المذاهب'
                          : 'A note on where the schools differ',
                      style: TextStyle(
                        fontSize: 12,
                        color: Aya.textTertiary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_diffOpen) ...[
            const SizedBox(height: 4),
            Text(
              diff,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.6,
                color: Aya.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItem(AzkarItem item, ThemeData theme) {
    return Container(
      margin: EdgeInsets.only(top: 12),
      padding: EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Aya.gold.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            item.arabic,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: Aya.scripture(
              item.arabic,
              TextStyle(
                fontSize: 24,
                height: 2.0,
                fontWeight: FontWeight.bold,
                color: Aya.textPrimary,
              ),
            ),
          ),
          if (item.reference.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${_isArabic ? 'المصدر' : 'Source'}: '
              '${localizeReference(item.reference)}',
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: Aya.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDone(ThemeData theme) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 40, 16, 24),
      children: [
        Icon(Icons.check_circle_outline, size: 56, color: Aya.gold),
        const SizedBox(height: 16),
        Text(
          _isArabic ? 'انتهت الخطوات' : 'That is the whole prayer',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Aya.gold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isArabic
              ? 'مررت على ${_digits('${_steps.length}')} خطوة كاملة.'
              : 'You went through all ${_steps.length} steps.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            height: 1.6,
            color: Aya.textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: OutlinedButton.icon(
            key: const Key('coach-restart'),
            onPressed: _restart,
            icon: const Icon(Icons.replay, size: 18),
            label: Text(_isArabic ? 'أعد من الأول' : 'Start again'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Aya.gold,
              side: BorderSide(color: Aya.gold),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 28),
        // The step-by-step screen is the new path; the scrolling guide it
        // replaced stays one tap away, so nobody loses the list they liked.
        Center(
          child: TextButton.icon(
            key: const Key('coach-guide'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SalahGuideScreen(),
                ),
              );
            },
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: Text(
              _isArabic ? 'الدليل الكامل للصلاة' : 'The full prayer guide',
              style: const TextStyle(fontSize: 13),
            ),
            style: TextButton.styleFrom(foregroundColor: Aya.goldMid),
          ),
        ),
      ],
    );
  }

  Widget _buildBar(ThemeData theme) {
    final canGoBack = _index > 0;
    final lastStep = !_isDone && _index == _steps.length - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Aya.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              key: const Key('coach-back'),
              onPressed: canGoBack ? _back : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: Aya.gold,
                side: BorderSide(
                  color: Aya.gold.withValues(alpha: canGoBack ? 0.7 : 0.2),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(_isArabic ? 'السابق' : 'Back'),
            ),
          ),
          // Finished: no greyed "Done" beside Back. A dead button on a
          // completed screen reads as unfinished, and Back already keeps the
          // last step one tap away.
          if (!_isDone) ...[
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const Key('coach-next'),
                onPressed: _next,
                style: FilledButton.styleFrom(
                  backgroundColor: Aya.primary,
                  foregroundColor: Aya.ground,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  lastStep
                      ? (_isArabic ? 'تم' : 'Done')
                      : (_isArabic ? 'التالي' : 'Next'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
