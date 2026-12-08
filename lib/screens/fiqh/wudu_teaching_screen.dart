import 'package:flutter/material.dart';

import '../../data/wudu_teaching_data.dart';
import '../../models/teaching_model.dart';
import '../../services/translation_service.dart';
import '../../theme/aya_design.dart';
import '../../utils/arabic_reference.dart';

/// Stage 2 of the teaching path: الوضوء.
///
/// The cards reuse the fiqh section card exactly as it is drawn in
/// FiqhTopicDetailScreen._buildSection: the same radius, the same divider
/// border, the same 6px gold bullet dot, and the source line in the same place
/// and style. The only additions are the numbered badge and the kind chip on
/// the step-by-step cards, which is what makes the eight movements read as a
/// sequence laid on top of the book's six obligatory parts.
class WuduTeachingScreen extends StatefulWidget {
  final bool? isEnglish;
  const WuduTeachingScreen({super.key, this.isEnglish});

  @override
  State<WuduTeachingScreen> createState() => _WuduTeachingScreenState();
}

class _WuduTeachingScreenState extends State<WuduTeachingScreen> {
  late bool _isEnglish;

  @override
  void initState() {
    super.initState();
    _isEnglish = widget.isEnglish ?? !TranslationService.isArabic;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = !_isEnglish;
    final stage = WuduTeachingData.stage;

    return Directionality(
      textDirection: _isEnglish ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            stage.getTitle(isArabic),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton(
              onPressed: () => setState(() => _isEnglish = !_isEnglish),
              child: Text(
                _isEnglish ? 'ع' : 'EN',
                style: const TextStyle(
                  color: Aya.gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              _buildStageHeader(stage, isArabic),
              _buildHeading(stage.getReadHeading(isArabic)),
              ...stage.readCards.map(
                (card) => _buildCard(card, theme, isArabic),
              ),
              const SizedBox(height: 6),
              _buildHeading(stage.getStepHeading(isArabic)),
              ...stage.stepCards.map(
                (card) => _buildCard(card, theme, isArabic),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStageHeader(TeachingStage stage, bool isArabic) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Aya.cardFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Aya.gold.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Aya.gold,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  stage.getLabel(isArabic),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Aya.ground,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  stage.getTitle(isArabic),
                  style: const TextStyle(
                    color: Aya.gold,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            stage.getIntro(isArabic),
            style: TextStyle(
              color: Aya.textPrimary,
              fontSize: isArabic ? 16 : 14.5,
              height: 1.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeading(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Aya.goldLight,
        ),
      ),
    );
  }

  Widget _buildCard(TeachingCard card, ThemeData theme, bool isArabic) {
    final title = card.getTitle(isArabic);
    final body = card.getBody(isArabic);
    final bullets = card.getBullets(isArabic);
    final source = card.getSource(isArabic);
    final kind = card.getKind(isArabic);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (card.number != null) ...[
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Aya.gold.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(color: Aya.gold.withValues(alpha: 0.7)),
                  ),
                  child: Text(
                    localizeReference('${card.number}'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Aya.gold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              if (kind.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Aya.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: Aya.gold.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    kind,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Aya.gold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Aya.textPrimary,
              ),
            ),
          ],
          if (bullets.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...bullets.map(
              (point) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Aya.gold,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        point,
                        style: const TextStyle(fontSize: 14, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (source.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              source,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: Aya.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
