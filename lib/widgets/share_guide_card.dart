import 'package:flutter/material.dart';

import '../services/azkar_data.dart';
import 'share_card_dialog.dart';

/// The body of a prayer-guide step on the shared card.
///
/// A step carries more than a dua: a note, up to three duas with their
/// references, a paragraph where the four schools differ and the source line.
/// Each dua sits in its own panel, which is deepened rather than lifted, so the
/// text keeps a darker surface under it.
List<ShareBlock> guideBlocks({
  required String note,
  required String body,
  required String diff,
  required String source,
  required List<AzkarItem> items,
  required bool isArabic,
}) {
  final blocks = <ShareBlock>[];

  if (note.isNotEmpty) {
    blocks.add(ShareBlock([ShareLine(note, ShareLineRole.prose)]));
  }

  for (final item in items.take(3)) {
    blocks.add(
      ShareBlock([
        ShareLine(item.arabic, ShareLineRole.quote),
        if (item.reference.isNotEmpty)
          ShareLine(item.reference, ShareLineRole.small, gapBefore: 10),
      ], panel: true),
    );
  }

  if (body.isNotEmpty) {
    blocks.add(ShareBlock([ShareLine(body, ShareLineRole.prose)]));
  }

  if (diff.isNotEmpty) {
    blocks.add(ShareBlock([ShareLine(diff, ShareLineRole.diff)], panel: true));
  }

  if (source.isNotEmpty) {
    blocks.add(
      ShareBlock([
        ShareLine(
          '${isArabic ? "المصدر" : "Source"}: $source',
          ShareLineRole.small,
        ),
      ]),
    );
  }

  return blocks;
}

/// One prayer-guide step on the shared card, in the style he picked.
class GuideShareCard extends StatelessWidget {
  final String title;
  final String note;
  final String body;
  final String diff;
  final String source;
  final List<AzkarItem> items;
  final bool isArabic;
  final ShareCardStyle style;

  const GuideShareCard({
    super.key,
    required this.title,
    required this.note,
    required this.body,
    required this.diff,
    required this.source,
    required this.items,
    required this.isArabic,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return ShareCardCanvas(
      header: title,
      blocks: guideBlocks(
        note: note,
        body: body,
        diff: diff,
        source: source,
        items: items,
        isArabic: isArabic,
      ),
      style: style,
      isArabic: isArabic,
    );
  }
}

/// Opens the share sheet for one prayer-guide step: the same sheet the azkar
/// share uses, with the step previewed in the chosen style and the same four
/// style pills, so he picks the look at share time.
Future<void> showShareGuideCard(
  BuildContext context, {
  required SalahStep step,
  required bool isArabic,
}) {
  final title = isArabic ? step.title : step.titleEn;

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => ShareCardDialog(
      title: title,
      categoryOrSource: title,
      cardBuilder: (theme) => GuideShareCard(
        title: title,
        note: isArabic ? step.note : step.noteEn,
        body: isArabic ? step.body : step.bodyEn,
        diff: isArabic ? step.diff : step.diffEn,
        source: step.source,
        items: step.items,
        isArabic: isArabic,
        style: ShareCardStyle.of(theme),
      ),
    ),
  );
}
