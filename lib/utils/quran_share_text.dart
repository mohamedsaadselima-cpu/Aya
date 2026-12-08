import 'package:flutter/services.dart';

/// The marks a verse carries when it leaves the app in a copy or a share.
///
/// The stored mushaf keeps the King Fahd encoding, including the Quranic open
/// tanwin (U+08F0, U+08F1, U+08F2). Those sit in Arabic Extended-A, which many
/// receiving apps' fonts do not cover, so a copied verse can arrive in another
/// app as empty boxes. Copy and share therefore send the standard tanwin
/// (U+064B, U+064C, U+064D), which every Arabic font has and which says the
/// same thing.
///
/// Letters and every other mark are left alone, and this never runs over the
/// stored text or the reader: the mushaf is drawn exactly as it ships.
String normaliseQuranicMarksForSharing(String text) => text
    .replaceAll('\u08F0', '\u064B') // open fathatan  -> fathatan
    .replaceAll('\u08F1', '\u064C') // open dammatan  -> dammatan
    .replaceAll('\u08F2', '\u064D'); // open kasratan -> kasratan

/// Puts one verse on the clipboard the way the reader does.
///
/// The copy action calls this rather than `Clipboard.setData` directly, so the
/// marks are prepared in one place and a test can read what actually reaches
/// the clipboard through the platform channel.
Future<void> copyAyahToClipboard(String ayahText) => Clipboard.setData(
      ClipboardData(text: normaliseQuranicMarksForSharing(ayahText)),
    );
