import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/translation_service.dart';
import '../theme/aya_design.dart';
import 'share_card_canvas.dart';

export 'share_card_canvas.dart';

class ShareCardDialog extends StatefulWidget {
  final String title;
  final String categoryOrSource;
  final String mainText;
  final String? translationText;
  final String? footnote;

  /// Replaces the single-text card with one the caller builds for each style.
  /// Used by the prayer-guide share, where the card carries a note, up to three
  /// duas with their references, a paragraph and a source line. The builder
  /// returns a fixed-size card: the dialog scales it for the preview and
  /// exports it at its own size, so every shared step is the same shape.
  final Widget Function(ShareCardTheme theme)? cardBuilder;

  const ShareCardDialog({
    super.key,
    this.title = '',
    this.categoryOrSource = '',
    this.mainText = '',
    this.translationText,
    this.footnote,
    this.cardBuilder,
  });

  @override
  State<ShareCardDialog> createState() => _ShareCardDialogState();
}

class _ShareCardDialogState extends State<ShareCardDialog> {
  final GlobalKey _repaintKey = GlobalKey();
  ShareCardTheme _selectedTheme = ShareCardTheme.darkGold;
  bool _isExporting = false;

  Future<void> _shareImage() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final boundary =
          _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        setState(() => _isExporting = false);
        return;
      }

      // The card is 1080 × 1920 and it is posted to a story, so the export is
      // exactly the card: 1080 × 1920, one pixel for one pixel.
      const maxRatio = 1.0;
      final image = await boundary.toImage(pixelRatio: maxRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        setState(() => _isExporting = false);
        return;
      }

      final buffer = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/share_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(filePath);
      await file.writeAsBytes(buffer);

      final isAr = TranslationService.isArabic;
      final ref = widget.categoryOrSource.isNotEmpty
          ? widget.categoryOrSource
          : widget.title;

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          text: isAr ? '$ref — الندى' : '$ref — Al Nada',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              TranslationService.isArabic
                  ? 'تعذر مشاركة الصورة: $e'
                  : 'Failed to share image: $e',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = TranslationService.isArabic;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          color: Aya.panelTop,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Aya.gold.withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Aya.ground.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Modal Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? 'مشاركة كصورة' : 'Share as Image',
                      style: const TextStyle(
                        color: Aya.gold,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Aya.textSecondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Live Preview Card. One widget, scaled to fit: the same node
                // is what gets exported, so the preview and the PNG cannot be
                // two different cards.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                  ),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: RepaintBoundary(
                      key: _repaintKey,
                      child: _cardFor(_selectedTheme),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Theme Style Selector
                Text(
                  isAr ? 'اختر النمط:' : 'Select Style:',
                  style: const TextStyle(
                    color: Aya.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildThemeChip(
                      ShareCardTheme.darkGold,
                      Aya.ground,
                      isAr ? 'ذهبي' : 'Dark Gold',
                    ),
                    _buildThemeChip(
                      ShareCardTheme.emerald,
                      Aya.panelTop,
                      isAr ? 'زمردي' : 'Emerald',
                    ),
                    _buildThemeChip(
                      ShareCardTheme.royalNavy,
                      Aya.ground,
                      isAr ? 'ملكي' : 'Navy',
                    ),
                    _buildThemeChip(
                      ShareCardTheme.parchment,
                      const Color(0xFFFBF8EE),
                      isAr ? 'ورقي' : 'Parchment',
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Action Buttons
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Aya.gold,
                      foregroundColor: Aya.ground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isExporting ? null : _shareImage,
                    icon: _isExporting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Aya.ground,
                            ),
                          )
                        : const Icon(Icons.share),
                    label: Text(
                      _isExporting
                          ? (isAr ? 'جاري التصدير...' : 'Exporting...')
                          : (isAr ? 'مشاركة الصورة' : 'Share Image'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The card for one style: the caller's card when it has one, otherwise the
  /// single-text card this sheet has always shown.
  Widget _cardFor(ShareCardTheme theme) {
    if (widget.cardBuilder != null) return widget.cardBuilder!(theme);
    return ShareCardCanvas(
      header: widget.categoryOrSource.isNotEmpty
          ? widget.categoryOrSource
          : widget.title,
      blocks: _defaultBlocks,
      style: ShareCardStyle.of(theme),
      isArabic: TranslationService.isArabic,
    );
  }

  /// A dua, a dhikr, an ayah or a hadith: one passage, its translation and its
  /// reference.
  List<ShareBlock> get _defaultBlocks {
    final arabic = RegExp(r'[\u0600-\u06FF]');
    final blocks = <ShareBlock>[
      ShareBlock([
        ShareLine(
          widget.mainText,
          arabic.hasMatch(widget.mainText)
              ? ShareLineRole.quote
              : ShareLineRole.latin,
        ),
      ]),
    ];

    final translation = widget.translationText;
    if (translation != null && translation.isNotEmpty) {
      blocks.add(
        ShareBlock([
          ShareLine(
            translation,
            arabic.hasMatch(translation)
                ? ShareLineRole.quote
                : ShareLineRole.translation,
          ),
        ], dividerBefore: true),
      );
    }

    final footnote = widget.footnote;
    if (footnote != null && footnote.isNotEmpty) {
      blocks.add(ShareBlock([ShareLine(footnote, ShareLineRole.small)]));
    }

    return blocks;
  }

  Widget _buildThemeChip(ShareCardTheme theme, Color bg, String label) {
    final isSelected = _selectedTheme == theme;
    return GestureDetector(
      onTap: () => setState(() => _selectedTheme = theme),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Aya.gold : Aya.hairline,
            width: isSelected ? 2.0 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: theme == ShareCardTheme.parchment
                ? Aya.ground
                : Aya.textPrimary,
          ),
        ),
      ),
    );
  }
}
