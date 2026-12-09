import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/quran_models.dart';
import '../utils/text_helpers.dart';
import '../theme/aya_design.dart';

class ShareAyahDialog extends StatefulWidget {
  final Ayah? ayah;
  final List<Ayah>? ayahs;
  final String surahName;
  final int surahNumber;
  final String fontFamily;

  const ShareAyahDialog({
    super.key,
    this.ayah,
    this.ayahs,
    required this.surahName,
    required this.surahNumber,
    this.fontFamily = Aya.mushafFamily,
  });

  @override
  State<ShareAyahDialog> createState() => _ShareAyahDialogState();
}

class _ShareAyahDialogState extends State<ShareAyahDialog> {
  final GlobalKey _globalKey = GlobalKey();
  bool _isGenerating = false;
  int _selectedThemeIndex = 0;
  String _langMode = 'both'; // 'both', 'ar_only', 'en_only'

  double _blackFramePadding = 0.0;
  bool _includeAyahNumbers = true;

  List<Ayah> get _ayahList {
    if (widget.ayahs != null && widget.ayahs!.isNotEmpty) {
      return widget.ayahs!;
    }
    if (widget.ayah != null) {
      return [widget.ayah!];
    }
    return [];
  }

  Ayah? get _firstAyah =>
      _ayahList.isNotEmpty ? _ayahList.first : widget.ayah;

  String get _headerRefText {
    final isAr = true;
    final firstNum = _firstAyah?.numberInSurah ?? 1;
    if (_ayahList.length <= 1) {
      return '${widget.surahName} • ${'آية'} $firstNum';
    } else {
      final numbers = _ayahList.map((a) => a.numberInSurah).toList()..sort();
      return '${widget.surahName} • ${'الآيات'} ${_rangeLabel(numbers, '، ')}';
    }
  }

  /// A contiguous run reads as a range; a selection with gaps is listed, so the
  /// card never claims ayat that are not on it.
  static String _rangeLabel(List<int> numbers, String separator) {
    if (numbers.isEmpty) return '';
    var contiguous = true;
    for (var i = 1; i < numbers.length; i++) {
      if (numbers[i] != numbers[i - 1] + 1) {
        contiguous = false;
        break;
      }
    }
    return contiguous
        ? '${numbers.first}-${numbers.last}'
        : numbers.join(separator);
  }

  String get _formattedTranslationText {
    return _ayahList
        .map((a) => a.translation)
        .where((t) => t.isNotEmpty)
        .join("\n\n");
  }

  final List<Map<String, dynamic>> _themes = [
    {
      'nameAr': 'ذهبي وداكن',
      'nameEn': 'Dark Gold',
      'bgColor': Aya.ground,
      'borderColor': Aya.gold,
      'textColor': Aya.textPrimary,
      'accentColor': Aya.gold,
    },
    {
      'nameAr': 'زمرّدي مذهب',
      'nameEn': 'Emerald',
      'bgColor': Aya.panelTop,
      'borderColor': const Color(0xFF81C784),
      'textColor': const Color(0xFFE8F5E9),
      'accentColor': const Color(0xFF81C784),
    },
    {
      'nameAr': 'نيلي ملكي',
      'nameEn': 'Royal Navy',
      'bgColor': Aya.ground,
      'borderColor': const Color(0xFF64B5F6),
      'textColor': const Color(0xFFE3F2FD),
      'accentColor': const Color(0xFF64B5F6),
    },
    {
      'nameAr': 'ورقي كريمي',
      'nameEn': 'Parchment',
      'bgColor': const Color(0xFFFBF8EE),
      'borderColor': const Color(0xFFB08968),
      'textColor': const Color(0xFF3D2C1E),
      'accentColor': const Color(0xFF7F5539),
    },
  ];

  Future<void> _captureAndShareImage() async {
    setState(() => _isGenerating = true);
    try {
      final boundary =
          _globalKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final maxRatio = boundary.size.height > 0
          ? (4096.0 / boundary.size.height).clamp(1.0, 2.5)
          : 2.5;
      final ui.Image image = await boundary.toImage(pixelRatio: maxRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final buffer = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final firstAyahNum = _firstAyah?.numberInSurah ?? 1;
      final filePath =
          '${tempDir.path}/ayah_${widget.surahNumber}_${firstAyahNum}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(filePath);
      await file.writeAsBytes(buffer);

      final isAr = true;
      final ref = _headerRefText;

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          text: 'آية من القرآن الكريم — $ref',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذر مشاركة الصورة',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeConfig = _themes[_selectedThemeIndex];
    final isAr = true;
    final theme = Theme.of(context);

    final showArabic = _langMode == 'both' || _langMode == 'ar_only';
    final showEnglish = _langMode == 'both' || _langMode == 'en_only';

    return Dialog(
      backgroundColor: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'مشاركة الآية كصورة',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text('العربية فقط'),
                    selected: _langMode == 'ar_only',
                    selectedColor: Aya.gold,
                    onSelected: (val) {
                      if (val) setState(() => _langMode = 'ar_only');
                    },
                  ),
                  ChoiceChip(
                    label: Text('الإنجليزية فقط'),
                    selected: _langMode == 'en_only',
                    selectedColor: Aya.gold,
                    onSelected: (val) {
                      if (val) setState(() => _langMode = 'en_only');
                    },
                  ),
                  ChoiceChip(
                    label: Text('كلاهما'),
                    selected: _langMode == 'both',
                    selectedColor: Aya.gold,
                    onSelected: (val) {
                      if (val) setState(() => _langMode = 'both');
                    },
                  ),
                  FilterChip(
                    avatar: Icon(
                      _includeAyahNumbers
                          ? Icons.format_list_numbered
                          : Icons.format_list_numbered_outlined,
                      size: 16,
                      color: _includeAyahNumbers ? Aya.ground : Aya.textTertiary,
                    ),
                    label: Text('أرقام الآيات'),
                    selected: _includeAyahNumbers,
                    selectedColor: Aya.gold,
                    onSelected: (val) => setState(() => _includeAyahNumbers = val),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Black Frame Padding Slider
              Row(
                children: [
                  const Icon(Icons.crop_square, size: 18, color: Aya.gold),
                  const SizedBox(width: 8),
                  Text(
                    'إطار أسود:',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  Expanded(
                    child: Slider(
                      value: _blackFramePadding,
                      min: 0.0,
                      max: 36.0,
                      divisions: 36,
                      activeColor: Aya.gold,
                      inactiveColor: theme.dividerColor,
                      onChanged: (val) => setState(() => _blackFramePadding = val),
                    ),
                  ),
                  Text(
                    '${_blackFramePadding.toInt()}px',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Live Image Preview Card wrapped in RepaintBoundary (Strict Horizontal/Landscape layout)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: RepaintBoundary(
                  key: _globalKey,
                  child: Container(
                    color: _blackFramePadding > 0 ? Aya.ground : Colors.transparent,
                    padding: EdgeInsets.all(_blackFramePadding),
                    child: Container(
                      width: 600,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                      decoration: BoxDecoration(
                        color: themeConfig['bgColor'] as Color,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: (themeConfig['borderColor'] as Color).withValues(alpha: 0.8),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Aya.ground.withValues(alpha: 0.3),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header Motif
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.star_outline_rounded,
                            color: themeConfig['accentColor'] as Color,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _headerRefText,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: themeConfig['accentColor'] as Color,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.star_outline_rounded,
                            color: themeConfig['accentColor'] as Color,
                            size: 16,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Arabic Text (If enabled) with Gold Ayah Numbering
                      if (showArabic)
                        Text.rich(
                          TextSpan(
                            children: [
                              for (int i = 0; i < _ayahList.length; i++) ...[
                                TextSpan(
                                  text: "${_ayahList[i].text} ",
                                  style: TextStyle(
                                    fontFamily: widget.fontFamily,
                                    fontSize: 22,
                                    height: 2.0,
                                    fontWeight: FontWeight.bold,
                                    color: themeConfig['textColor'] as Color,
                                  ),
                                ),
                                if (_includeAyahNumbers)
                                  // The card is drawn with our own font, so the
                                  // end-of-ayah mark is the printed rosette:
                                  // U+06DD with its digits, in the mushaf face
                                  // alone, which closes the ornament around
                                  // them. The share *text* keeps the ornate
                                  // parenthesis pair, because U+06DD in a
                                  // recipient's own font is a missing glyph on
                                  // most phones.
                                  TextSpan(
                                    text:
                                        "\u06DD${toArabicDigits(_ayahList[i].numberInSurah)} ",
                                    style: TextStyle(
                                      fontFamily: widget.fontFamily,
                                      fontFamilyFallback: const <String>[],
                                      fontSize: 20,
                                      height: 2.0,
                                      fontWeight: FontWeight.normal,
                                      color: Aya.gold,
                                    ),
                                  ),
                              ],
                            ],
                          ),
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                        ),

                        // Translation (If enabled & present)
                        if (showEnglish && _formattedTranslationText.isNotEmpty) ...[
                          if (showArabic) const SizedBox(height: 12),
                          Text(
                            _formattedTranslationText,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: (themeConfig['textColor'] as Color).withValues(alpha: 0.85),
                            ),
                          ),
                        ],

                      const SizedBox(height: 16),

                      // Footer branding (Aya • آية)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 30,
                            height: 1,
                            color: (themeConfig['accentColor'] as Color).withValues(alpha: 0.4),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Al Nada • الندى',
                            style: TextStyle(
                              fontSize: 10,
                              color: (themeConfig['accentColor'] as Color).withValues(alpha: 0.7),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 30,
                            height: 1,
                            color: (themeConfig['accentColor'] as Color).withValues(alpha: 0.4),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

              const SizedBox(height: 16),

              // Theme Style Picker
              SizedBox(
                height: 34,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _themes.length,
                  itemBuilder: (ctx, idx) {
                    final t = _themes[idx];
                    final isSelected = idx == _selectedThemeIndex;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedThemeIndex = idx),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: (t['bgColor'] as Color),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? (t['accentColor'] as Color)
                                : Aya.textTertiary.withValues(alpha: 0.3),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Text(
                          t['nameAr'],
                          style: TextStyle(
                            fontSize: 11,
                            color: t['textColor'] as Color,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              // Share Action Button
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Aya.gold,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isGenerating ? null : _captureAndShareImage,
                  icon: _isGenerating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Aya.ground,
                          ),
                        )
                      : const Icon(Icons.share, color: Aya.ground),
                  label: Text(
                    'مشاركة الصورة',
                    style: const TextStyle(
                      color: Aya.ground,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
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
}
