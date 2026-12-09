import 'dart:async';

import 'package:flutter/material.dart';
import '../services/azkar_data.dart';
import '../theme/aya_design.dart';
import '../widgets/share_guide_card.dart';
import 'fiqh/wudu_teaching_screen.dart';
import '../utils/arabic_reference.dart';

/// How the prayer is performed, step by step.
///
/// Each step is a gold card that opens when tapped, showing what is said in
/// that step with its source, plus one short line wherever the four schools
/// differ. The texts come from [AzkarData.salahSteps], which reuses the
/// AzkarItem objects of the ordinary azkar lists so the two stay in sync.
class SalahGuideScreen extends StatefulWidget {
  /// Which section to open the guide at, so a home-screen tile lands straight
  /// on its own prayer. Empty opens at the top. Otherwise one of the step
  /// groups: "during" (the fard), "istikhara", "janazah", "qiyam", "nawafil"
  /// or "kusuf".
  final String initialGroup;

  const SalahGuideScreen({super.key, this.initialGroup = ''});

  @override
  State<SalahGuideScreen> createState() => _SalahGuideScreenState();
}

class _SalahGuideScreenState extends State<SalahGuideScreen> {
  /// The app's gold, used for fills and borders.
  static const Color _gold = Aya.gold;

  /// A deeper gold so gold text stays readable on the light themes.
  static const Color _goldDeep = Aya.goldDim;

  static const Color _inkOnGold = Aya.ground;

  /// Indices of the steps the reader has opened. The first step starts open.
  final Set<int> _open = <int>{0};

  final ScrollController _scrollController = ScrollController();

  /// One key per step group, so [initialGroup] can scroll straight to it.
  final Map<String, GlobalKey> _groupKeys = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    if (widget.initialGroup.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToGroup());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _jumpToGroup() {
    if (!mounted) return;
    final target = _groupKeys[widget.initialGroup]?.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      alignment: 0.02,
    );
  }

  bool get _isArabic => true;

  Color _goldInk(ThemeData theme) =>
      theme.brightness == Brightness.light ? _goldDeep : _gold;

  void _toggle(int index) {
    setState(() {
      if (_open.contains(index)) {
        _open.remove(index);
      } else {
        _open.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final steps = <SalahStep>[
      ...AzkarData.salahSteps,
      ...AzkarData.salahMoreSteps,
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            "كيفية الصلاة",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            // The guide is where a beginner starts, and the teaching path is
            // how a beginner learns, so wudu is reachable from here as well as
            // from the fiqh screen.
            IconButton(
              icon: const Icon(Icons.water_drop_outlined),
              tooltip: "الوضوء خطوة بخطوة",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WuduTeachingScreen(isEnglish: !_isArabic),
                  ),
                );
              },
            ),
          ],
        ),
        body: SafeArea(
          // A plain scroll view rather than a lazy list: every step is built at
          // once, so a tile can scroll to its section on the first frame.
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(
                  theme,
                  steps.where((step) => step.summary.isEmpty).length,
                ),
                ..._buildSteps(theme, steps),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, int total) {
    final hint = "$total خطوة: الفريضة من الوضوء إلى السلام، ثم صلاة الاستخارة والجنازة وقيام الليل والنوافل والكسوف، كل خطوة بما يُقال فيها ومصدره. اضغط على أي خطوة.";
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
          Text(
            "الصلاة خطوة بخطوة",
            style: const TextStyle(
              color: Aya.gold,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hint,
            style: Aya.scripture(
              hint,
              TextStyle(
                color: Aya.textPrimary,
                fontSize: 16.5,
                height: 1.8,
              ),
              isArabic: _isArabic,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSteps(ThemeData theme, List<SalahStep> steps) {
    final widgets = <Widget>[];
    String currentGroup = '';
    var number = 0;

    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      if (step.group != currentGroup) {
        currentGroup = step.group;
        widgets.add(_buildGroupLabel(theme, currentGroup));
      }
      if (step.summary.isNotEmpty) {
        widgets.add(_buildSummaryCard(theme, step));
      } else {
        number += 1;
        widgets.add(_buildStepCard(theme, i, number, step));
      }
    }
    return widgets;
  }

  Widget _buildGroupLabel(ThemeData theme, String group) {
    final goldInk = _goldInk(theme);
    late final String label;
    switch (group) {
      case 'before':
        label = "قبل الصلاة";
        break;
      case 'after':
        label = "بعد الصلاة";
        break;
      case 'istikhara':
        label = "صلاة الاستخارة";
        break;
      case 'janazah':
        label = "صلاة الجنازة";
        break;
      case 'qiyam':
        label = "قيام الليل";
        break;
      case 'nawafil':
        label = "النوافل";
        break;
      case 'kusuf':
        label = "صلاة الكسوف والخسوف";
        break;
      default:
        label = "في الصلاة";
    }

    return KeyedSubtree(
      key: _groupKeys.putIfAbsent(group, () => GlobalKey()),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: _gold,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: goldInk,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: Aya.tracking(0.2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The one-line card that opens each prayer: rak'ahs, time, and whether it
  /// is prayed alone or in congregation.
  Widget _buildSummaryCard(ThemeData theme, SalahStep step) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Aya.cardFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Aya.gold.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: Aya.gold.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            step.title,
            style: const TextStyle(
              color: Aya.gold,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            step.summary,
            style: Aya.scripture(
              step.summary,
              TextStyle(
                color: Aya.textPrimary,
                fontSize: 16.5,
                height: 1.8,
              ),
              isArabic: _isArabic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard(ThemeData theme, int index, int number, SalahStep step) {
    final isOpen = _open.contains(index);
    final goldInk = _goldInk(theme);

    final title = step.title;
    final note = step.note;
    final body = step.body;
    final diff = step.diff;
    final repeatText = step.repeat;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _toggle(index),
          // No ripple. The default splash blooms as a grey disc across the
          // whole card, and the share icon sits inside this tap target, so
          // every share press started one over the step just before the sheet
          // appeared. A flat gold tint on press is the only feedback.
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Aya.gold.withValues(alpha: 0.05),
          child: Ink(
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _gold.withValues(alpha: isOpen ? 0.95 : 0.60),
                width: isOpen ? 1.8 : 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: _gold.withValues(alpha: isOpen ? 0.20 : 0.07),
                  blurRadius: isOpen ? 16 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: Aya.gold, width: 1.6),
                        ),
                        child: Text(
                          "$number",
                          style: const TextStyle(
                            color: Aya.gold,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: goldInk,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (isOpen)
                        IconButton(
                          icon: const Icon(Icons.share_rounded, size: 19),
                          color: Aya.gold,
                          visualDensity: VisualDensity.compact,
                          // No splash: the sheet should simply appear.
                          splashColor: Colors.transparent,
                          highlightColor: Aya.gold.withValues(alpha: 0.10),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 34,
                            minHeight: 34,
                          ),
                          tooltip: 'مشاركة كصورة',
                          onPressed: () {
                            unawaited(
                              showShareGuideCard(
                                context,
                                step: step,
                                isArabic: _isArabic,
                              ),
                            );
                          },
                        ),
                      Icon(
                        isOpen ? Icons.expand_less : Icons.expand_more,
                        color: _gold,
                        size: 24,
                      ),
                    ],
                  ),
                  if (repeatText.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.repeat, size: 13, color: _goldInk(theme)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            repeatText,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Aya.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (isOpen) ...[
                    if (note.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        note,
                        style: Aya.scripture(
                          note,
                          TextStyle(
                            fontSize: 17,
                            height: 1.9,
                            color: Aya.textPrimary,
                          ),
                          isArabic: _isArabic,
                        ),
                      ),
                    ],
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        body,
                        style: Aya.scripture(
                          body,
                          TextStyle(
                            fontSize: 17.5,
                            height: 1.95,
                            color: Aya.textPrimary,
                          ),
                          isArabic: _isArabic,
                        ),
                      ),
                    ],
                    if (diff.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.30),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _gold.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.compare_arrows, size: 15, color: goldInk),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                diff,
                                style: Aya.scripture(
                                  diff,
                                  TextStyle(
                                    fontSize: 16.5,
                                    height: 1.85,
                                    color: Aya.textPrimary,
                                  ),
                                  isArabic: _isArabic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (step.source.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        "${'المصدر'}: ${localizeReference(step.source)}",
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: Aya.textSecondary,
                        ),
                      ),
                    ],
                    for (final item in step.items) _buildItem(item, theme),
                  ] else ...[
                    const SizedBox(height: 6),
                    Text(
                      "اضغط لعرض النص والمصدر",
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Aya.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(AzkarItem item, ThemeData theme) {
    final muted =
        Aya.textSecondary ??
        theme.textTheme.bodyMedium?.color;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _gold.withValues(alpha: 0.22)),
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
              const TextStyle(
                fontSize: 21,
                height: 1.95,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "${'المصدر'}: ${localizeReference(item.reference)}",
            style: const TextStyle(
              fontSize: 11,
              height: 1.4,
              color: Aya.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
