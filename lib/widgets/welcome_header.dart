import 'package:flutter/material.dart';
import '../services/translation_service.dart';
import '../services/quran_verses.dart';
import '../theme/aya_design.dart';

class WelcomeHeader extends StatelessWidget {
  final bool isDark;
  final PredefinedVerse _randomVerse;

  const WelcomeHeader({
    super.key,
    required this.isDark,
    required PredefinedVerse randomVerse,
  }) : _randomVerse = randomVerse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [Aya.panelBottom, Aya.ground]
              : [Aya.goldMid, Aya.goldMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            TranslationService.t('welcome'),
            style: TextStyle(
              color: isDark
                  ? Aya.gold
                  : Aya.textPrimary.withValues(alpha: 0.9),
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: Aya.tracking(2),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            TranslationService.t('blessed_day'),
            style: const TextStyle(
              color: Aya.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          // The verse is scripture: the one face allowed to draw it, with its
          // floor. The reference under it is not, and stays in the sans face.
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: _randomVerse.arabic,
                  style: Aya.ayahStyle(
                    14,
                    color: Aya.textPrimary.withValues(alpha: 0.85),
                  ),
                ),
                TextSpan(
                  text: TranslationService.isArabic
                      ? '\n\n— سورة ${_randomVerse.surahNameAr} '
                            '(${_randomVerse.surahNumber}:${_randomVerse.ayahNumber})'
                      : '\n\n${_randomVerse.translation}\n— Surah '
                            '${_randomVerse.surahNameEn} '
                            '(${_randomVerse.surahNumber}:${_randomVerse.ayahNumber})',
                  style: TextStyle(
                    color: Aya.textPrimary.withValues(alpha: 0.7),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
