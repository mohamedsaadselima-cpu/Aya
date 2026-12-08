import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/azkar_data.dart';
import '../theme/aya_design.dart';
import 'share_card_916.dart';

/// The body of a [ShareCard916] when the card carries a prayer-guide step
/// instead of an ayah.
///
/// The frame, the star, the droplet and the «تطبيق الندى» footer come from the
/// ayah card, so a guide card and an ayah card are visibly the same card. Only
/// the middle changes. The whole block is laid out once at its natural height
/// and scaled down only if it would not fit the slot, so a long step gets
/// smaller instead of being cut off at the frame.
class ShareGuideBody extends StatelessWidget {
  final String note;
  final String body;
  final String diff;
  final String source;
  final List<AzkarItem> items;
  final bool isArabic;

  const ShareGuideBody({
    super.key,
    required this.note,
    required this.body,
    required this.diff,
    required this.source,
    required this.items,
    required this.isArabic,
  });

  static const double _measure = 840;

  static const TextStyle _prose = TextStyle(
    fontFamily: 'NotoSansArabic',
    fontSize: 28,
    height: 1.75,
    color: Aya.textPrimary,
  );

  static const TextStyle _quote = TextStyle(
    fontFamily: 'Amiri',
    fontSize: 40,
    height: 1.9,
    fontWeight: FontWeight.w700,
    color: Aya.textPrimary,
  );

  static const TextStyle _small = TextStyle(
    fontFamily: 'NotoSansArabic',
    fontSize: 20,
    height: 1.5,
    color: Aya.textSecondary,
  );

  @override
  Widget build(BuildContext context) {
    // Arabic is right to left; the English build of the same step is not, and
    // an RTL paragraph direction puts its closing punctuation on the wrong end.
    final dir = isArabic ? TextDirection.rtl : TextDirection.ltr;
    final blocks = <Widget>[];

    if (note.isNotEmpty) {
      blocks
        ..add(
          Text(
            note,
            textAlign: TextAlign.center,
            textDirection: dir,
            style: _prose,
          ),
        )
        ..add(const SizedBox(height: 24));
    }

    for (final item in items.take(3)) {
      blocks.add(
        Text(
          item.arabic,
          textAlign: TextAlign.center,
          textDirection: dir,
          style: _quote,
        ),
      );
      if (item.reference.isNotEmpty) {
        blocks
          ..add(const SizedBox(height: 12))
          ..add(
            Text(
              item.reference,
              textAlign: TextAlign.center,
              textDirection: dir,
              style: _small,
            ),
          );
      }
      blocks.add(const SizedBox(height: 24));
    }

    if (body.isNotEmpty) {
      blocks
        ..add(
          Text(
            body,
            textAlign: TextAlign.center,
            textDirection: dir,
            style: _prose,
          ),
        )
        ..add(const SizedBox(height: 24));
    }

    if (diff.isNotEmpty) {
      blocks
        ..add(
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Aya.hairline, width: 1.5),
            ),
            child: Text(
              diff,
              textAlign: TextAlign.center,
              textDirection: dir,
              style: _prose.copyWith(fontSize: 24, height: 1.6),
            ),
          ),
        )
        ..add(const SizedBox(height: 24));
    }

    if (source.isNotEmpty) {
      blocks.add(
        Text(
          '${isArabic ? "المصدر" : "Source"}: $source',
          textAlign: TextAlign.center,
          textDirection: dir,
          style: _small,
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: SizedBox(
        width: _measure,
        child: Column(mainAxisSize: MainAxisSize.min, children: blocks),
      ),
    );
  }
}

/// Opens the share sheet for one prayer-guide step: the finished card, and one
/// button that exports it as a PNG and hands it to the system share sheet.
Future<void> showShareGuideCard(
  BuildContext context, {
  required SalahStep step,
  required bool isArabic,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Aya.ground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _ShareGuideSheet(step: step, isArabic: isArabic),
  );
}

class _ShareGuideSheet extends StatefulWidget {
  final SalahStep step;
  final bool isArabic;

  const _ShareGuideSheet({required this.step, required this.isArabic});

  @override
  State<_ShareGuideSheet> createState() => _ShareGuideSheetState();
}

class _ShareGuideSheetState extends State<_ShareGuideSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      // The card lays out at its own 1080 × 1920 inside the preview, so this
      // exports at 1620 × 2880 whatever size the phone draws the preview at.
      final image = await boundary.toImage(pixelRatio: 1.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final tempDir = await getTemporaryDirectory();
      final path =
          '${tempDir.path}/alnada_guide_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(path).writeAsBytes(byteData.buffer.asUint8List());

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path)],
          text: widget.isArabic ? 'تطبيق الندى' : 'Al Nada',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.isArabic
                  ? 'تعذر مشاركة الصورة: $e'
                  : 'Could not share the image: $e',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isArabic;
    final step = widget.step;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isAr ? 'مشاركة كصورة' : 'Share as image',
                    style: const TextStyle(
                      color: Aya.gold,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Aya.textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.contain,
                child: RepaintBoundary(
                  key: _boundaryKey,
                  child: ShareCard916(
                    cartoucheLabel: isAr ? step.title : step.titleEn,
                    content: ShareGuideBody(
                      note: isAr ? step.note : step.noteEn,
                      body: isAr ? step.body : step.bodyEn,
                      diff: isAr ? step.diff : step.diffEn,
                      source: step.source,
                      items: step.items,
                      isArabic: isAr,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _share,
                icon: const Icon(Icons.ios_share, size: 18),
                label: Text(isAr ? 'مشاركة' : 'Share'),
                style: FilledButton.styleFrom(
                  backgroundColor: Aya.gold,
                  foregroundColor: Aya.ground,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
