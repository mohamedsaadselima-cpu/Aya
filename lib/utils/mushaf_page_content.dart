import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../models/quran_models.dart';
import '../services/tajweed_service.dart';
import '../theme/aya_design.dart';
import 'mushaf_lines.dart';
import 'text_helpers.dart';

/// One page's worth of paintable content: the pieces the line builder breaks,
/// the style every painted character already carries, and the exact text of
/// each ayah for the header.
///
/// This used to live inline in the reader's ListView itemBuilder, which meant a
/// page's pieces could only be built by a widget that was on its way to the
/// screen. Extracting it lets the reader prepare the next page ahead of time
/// with the same code that paints the current one, so the two can never drift.
class MushafPageContent {
  const MushafPageContent({
    required this.pieces,
    required this.stylePerChar,
    required this.ayahTexts,
    required this.markStyle,
    required this.chunkStyle,
  });

  final List<MushafPiece> pieces;
  final List<TextStyle> stylePerChar;
  final List<String> ayahTexts;
  final TextStyle markStyle;
  final TextStyle chunkStyle;
}

/// Builds one page's content.
///
/// [recognizerFor] is the only thing that allocates something that has to be
/// cleaned up. Pass null to build the content for measuring only, which is what
/// a prefetch does: a page that is prepared and never shown must leave nothing
/// behind. Nothing here touches the widget state.
MushafPageContent buildMushafPageContent({
  required List<Ayah> chunk,
  required BuildContext context,
  required TextStyle Function(Ayah ayah) verseStyleOf,
  required bool Function(Ayah ayah) isMasked,
  required bool tajweedEnabled,
  required Color blurColor,
  GestureRecognizer? Function(Ayah ayah)? recognizerFor,
}) {
  final List<MushafPiece> pieces = <MushafPiece>[];
  final List<TextStyle> stylePerChar = <TextStyle>[];
  final List<String> ayahTexts = <String>[];
  int flat = 0;
  TextStyle chunkStyle = const TextStyle();
  TextStyle markStyle = chunkStyle;

  void addPiece(
    String text,
    TextStyle style,
    int ayahIndex, {
    bool isMark = false,
  }) {
    if (text.isEmpty) return;
    pieces.add(MushafPiece(text, ayahIndex, isMark: isMark, start: flat));
    stylePerChar.addAll(List<TextStyle>.filled(text.length, style));
    flat += text.length;
  }

  for (int i = 0; i < chunk.length; i++) {
    final Ayah ayah = chunk[i];
    final TextStyle verseStyle = verseStyleOf(ayah);
    final bool masked = isMasked(ayah);
    final GestureRecognizer? rec = recognizerFor?.call(ayah);

    final List<InlineSpan> rawSpans = TajweedService.buildSpans(
      text: '${ayah.text} ',
      baseStyle: verseStyle,
      context: context,
      isEnabled: tajweedEnabled && !masked,
      ayahRecognizer: rec,
    );

    if (masked) {
      for (final InlineSpan span in rawSpans) {
        if (span is TextSpan && (span.text?.isNotEmpty ?? false)) {
          addPiece(
            span.text!,
            (span.style ?? verseStyle).copyWith(
              color: Colors.transparent,
              shadows: <Shadow>[Shadow(color: blurColor, blurRadius: 16)],
            ),
            i,
          );
        }
      }
    } else {
      for (final InlineSpan span in rawSpans) {
        if (span is TextSpan && (span.text?.isNotEmpty ?? false)) {
          addPiece(span.text!, span.style ?? verseStyle, i);
        }
      }
    }

    // The end of an ayah is U+06DD with its number after it, drawn in the
    // mushaf face alone. That face closes the rosette around the digits through
    // a calt rule. A no-break space binds the marker to the last word of its
    // ayah, so it can never be pushed alone onto a line of its own. Its size
    // comes from the body style, so it sits level with the text, and its colour
    // is the gold that clears 4.5:1 on both grounds.
    markStyle = verseStyle.copyWith(
      fontSize: (verseStyle.fontSize ?? 22) * 1.15,
      color: Aya.goldMid,
      fontFamilyFallback: const <String>[],
      fontWeight: FontWeight.normal,
    );
    addPiece(
      '\u00A0\u06DD${toArabicDigits(ayah.numberInSurah)}',
      markStyle,
      i,
      isMark: true,
    );
    ayahTexts.add(
      '${ayah.text} \u00A0\u06DD${toArabicDigits(ayah.numberInSurah)}',
    );
    chunkStyle = verseStyle;
  }

  return MushafPageContent(
    pieces: pieces,
    stylePerChar: stylePerChar,
    ayahTexts: ayahTexts,
    markStyle: markStyle,
    chunkStyle: chunkStyle,
  );
}
