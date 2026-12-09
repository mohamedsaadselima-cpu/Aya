import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/fiqh_chapters_data.dart';
import '../../data/fiqh_data.dart';
import '../../models/fiqh_model.dart';
import '../../models/islamic_library_models.dart';
import '../../services/azkar_data.dart';
import '../../services/storage_service.dart';
import '../../services/translation_service.dart';
import '../full_book_reader_screen.dart';
import 'fiqh_topic_detail_screen.dart';
import 'salah_coach_screen.dart';
import 'sujood_sahw_wizard_screen.dart';
import 'wudu_teaching_screen.dart';
import 'zakat_calculator_screen.dart';
import '../../theme/aya_design.dart';

class FiqhScreen extends StatefulWidget {
  final StorageService? storage;
  const FiqhScreen({super.key, this.storage});

  @override
  State<FiqhScreen> createState() => _FiqhScreenState();
}

class _FiqhScreenState extends State<FiqhScreen> {
  // Topic Guides state
  String _selectedCategoryId = 'all';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  // Book Chapters state
  String _selectedChapterCategory = 'الكل';
  String _chapterSearchQuery = '';
  final _chapterSearchController = TextEditingController();

  StorageService? _storage;
  bool _isEnglish = false;

  @override
  void initState() {
    super.initState();
    _storage = widget.storage;
    _isEnglish = widget.storage?.getBool(
          'fiqh_screen_is_english',
          defaultValue: !TranslationService.isArabic,
        ) ??
        !TranslationService.isArabic;
    if (_isEnglish) {
      _selectedChapterCategory = 'All';
    }
    if (_storage == null) {
      StorageService.getInstance().then((s) {
        if (mounted) {
          setState(() {
            _storage = s;
            _isEnglish = s.getBool(
              'fiqh_screen_is_english',
              defaultValue: !TranslationService.isArabic,
            );
            _selectedChapterCategory = _isEnglish ? 'All' : 'الكل';
          });
        }
      });
    }
  }

  void _toggleLanguage() {
    HapticFeedback.lightImpact();
    setState(() {
      _isEnglish = !_isEnglish;
      _selectedChapterCategory = _isEnglish ? 'All' : 'الكل';
    });
    _storage?.setBool('fiqh_screen_is_english', _isEnglish);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _chapterSearchController.dispose();
    super.dispose();
  }

  bool _isChapterRead(int id) {
    return _storage?.getBool('fiqh_chapter_read_$id', defaultValue: false) ?? false;
  }

  void _toggleChapterRead(int id) {
    HapticFeedback.lightImpact();
    final current = _isChapterRead(id);
    _storage?.setBool('fiqh_chapter_read_$id', !current);
    setState(() {});
  }

  int get _readChaptersCount {
    return FiqhChaptersData.chapters.where((c) => _isChapterRead(c.id)).length;
  }

  Future<void> _openFullBookReader() async {
    final storage = _storage ?? await StorageService.getInstance();
    await storage.setBool('book_reader_is_english', _isEnglish);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullBookReaderScreen(
          bookKey: 'fiqh_muyassar',
          defaultTitleAr: 'كتاب الفقه الميسر في ضوء الكتاب والسنة',
          defaultTitleEn: 'Al-Fiqh Al-Muyassar (Simplified Fiqh)',
          storage: storage,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openChapterReader(FiqhChapter chapter) async {
    final storage = _storage ?? await StorageService.getInstance();
    await storage.setBool('book_reader_is_english', _isEnglish);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullBookReaderScreen(
          bookKey: 'fiqh_muyassar',
          defaultTitleAr: chapter.titleAr,
          defaultTitleEn: chapter.titleEn,
          storage: storage,
          startPage: chapter.bookStartPage,
          endPage: chapter.bookEndPage,
          startPageEn: chapter.bookStartPageEn,
          endPageEn: chapter.bookEndPageEn,
          scopeTitleAr: 'الفقه الميسر: ${chapter.titleAr}',
          scopeTitleEn: 'Al-Fiqh Al-Muyassar: ${chapter.titleEn}',
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  List<FiqhChapter> get _filteredChapters {
    final isArabic = !_isEnglish;
    var list = FiqhChaptersData.chapters;

    if (_selectedChapterCategory != 'الكل' && _selectedChapterCategory != 'All') {
      list = list.where((c) {
        return isArabic
            ? c.categoryAr == _selectedChapterCategory
            : c.categoryEn == _selectedChapterCategory;
      }).toList();
    }

    if (_chapterSearchQuery.isNotEmpty) {
      final q = _chapterSearchQuery.toLowerCase();
      list = list.where((c) {
        return c.titleAr.toLowerCase().contains(q) ||
            c.titleEn.toLowerCase().contains(q) ||
            c.summaryAr.toLowerCase().contains(q) ||
            c.summaryEn.toLowerCase().contains(q);
      }).toList();
    }

    return list;
  }

  List<FiqhTopic> get _filteredTopics {
    final isArabic = !_isEnglish;
    List<FiqhTopic> list = _searchQuery.isEmpty
        ? FiqhData.topics
        : FiqhData.searchTopics(_searchQuery, isArabic);

    if (_selectedCategoryId != 'all') {
      list = list.where((t) => t.categoryId == _selectedCategoryId).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isArabic = !_isEnglish;

    return Directionality(
      textDirection: _isEnglish ? TextDirection.ltr : TextDirection.rtl,
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              isArabic ? 'الفقه الإسلامي' : 'Islamic Fiqh',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Aya.gold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Aya.gold.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    _isEnglish ? 'EN' : 'عربي',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Aya.gold,
                    ),
                  ),
                ),
                tooltip: _isEnglish ? 'Switch to Arabic (عربي)' : 'Switch to English (EN)',
                onPressed: _toggleLanguage,
              ),
            ],
          bottom: TabBar(
            indicatorColor: Aya.gold,
            labelColor: Aya.gold,
            unselectedLabelColor:
                Aya.textSecondary,
            indicatorWeight: 3,
            tabs: [
              Tab(
                icon: const Icon(Icons.school_outlined, size: 20),
                text: isArabic ? 'تعلّم' : 'Learn',
              ),
              Tab(
                icon: const Icon(Icons.menu_book_rounded, size: 20),
                text: isArabic ? 'الأبواب (١٥)' : 'Chapters (15)',
              ),
              Tab(
                icon: const Icon(Icons.widgets_outlined, size: 20),
                text: isArabic ? 'الأدوات والدليل' : 'Tools & Guides',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildTeachingTab(theme, isArabic),
            _buildChaptersTab(theme, isArabic),
            _buildGuidesAndToolsTab(theme, isArabic),
          ],
        ),
      ),
    ),
  );
}

  // ---------------------------------------------------------------------------
  // TAB 2: BOOK CHAPTERS (فصول وأبواب كتاب الفقه الميسر)
  // ---------------------------------------------------------------------------
  Widget _buildChaptersTab(ThemeData theme, bool isArabic) {
    final chapters = _filteredChapters;
    final categories =
        isArabic ? FiqhChaptersData.categoriesAr : FiqhChaptersData.categoriesEn;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Reading progress banner
                _buildReadingProgressBanner(theme, isArabic),
                const SizedBox(height: 14),

                // Chapter Search Bar
                TextField(
                  controller: _chapterSearchController,
                  onChanged: (val) {
                    setState(() => _chapterSearchQuery = val.trim());
                  },
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'ابحث في أبواب الفقه الميسر...'
                        : 'Search book chapters...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: Aya.textSecondary,
                    ),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _chapterSearchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _chapterSearchController.clear();
                              setState(() => _chapterSearchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: theme.cardColor,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Category chips
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    itemBuilder: (context, i) {
                      final cat = categories[i];
                      final isSelected = _selectedChapterCategory == cat ||
                          (_selectedChapterCategory == 'الكل' && cat == 'All') ||
                          (_selectedChapterCategory == 'All' && cat == 'الكل');
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          selected: isSelected,
                          showCheckmark: false,
                          label: Text(cat),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? Aya.ground : null,
                          ),
                          selectedColor: Aya.gold,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: isSelected
                                  ? Aya.gold
                                  : theme.dividerColor.withValues(alpha: 0.5),
                            ),
                          ),
                          onSelected: (_) {
                            setState(() => _selectedChapterCategory = cat);
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),

        // Chapters List
        if (chapters.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 54,
                      color: theme.disabledColor,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isArabic ? 'لم نجد أبواباً مطابقة' : 'No matching chapters found',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final chapter = chapters[index];
                  return _buildChapterCard(chapter, theme, isArabic);
                },
                childCount: chapters.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildReadingProgressBanner(ThemeData theme, bool isArabic) {
    final total = FiqhChaptersData.chapters.length;
    final read = _readChaptersCount;
    final progress = total > 0 ? (read / total) : 0.0;
    final percent = (progress * 100).toInt();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Aya.ground.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Aya.gold.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Aya.gold,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic
                          ? 'تقدم قراءة كتاب الفقه الميسر'
                          : 'Al-Fiqh Al-Muyassar Progress',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isArabic
                          ? 'أتممت قراءة $read من أصل $total كتاباً وباباً'
                          : 'Completed $read of $total chapters',
                      style: TextStyle(
                        fontSize: 12,
                        color: Aya.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Aya.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: theme.dividerColor.withValues(alpha: 0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Aya.gold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChapterCard(FiqhChapter chapter, ThemeData theme, bool isArabic) {
    final isRead = _isChapterRead(chapter.id);
    final pageCount = chapter.bookEndPage - chapter.bookStartPage + 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRead
              ? Aya.goldMid.withValues(alpha: 0.5)
              : theme.dividerColor.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Aya.ground.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openChapterReader(chapter),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Number + Category + Read toggle
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Aya.gold.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Aya.gold.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      '${chapter.number}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Aya.gold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // The category chip takes whatever the badge and the read
                  // toggle leave, and ellipsises past that: the badge and the
                  // toggle keep their size, so the row cannot overflow on a
                  // narrow phone or a long category name.
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: theme.dividerColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isArabic ? chapter.categoryAr : chapter.categoryEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: Aya.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: Icon(
                      isRead ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: isRead ? Aya.goldMid : theme.disabledColor,
                      size: 22,
                    ),
                    tooltip: isArabic
                        ? (isRead ? 'تمت القراءة' : 'تحديد كمقروء')
                        : (isRead ? 'Completed' : 'Mark as read'),
                    onPressed: () => _toggleChapterRead(chapter.id),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Title
              Text(
                isArabic ? chapter.titleAr : chapter.titleEn,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isArabic ? chapter.titleEn : chapter.titleAr,
                style: TextStyle(
                  fontSize: 13,
                  color: Aya.textSecondary,
                ),
              ),
              const SizedBox(height: 6),

              // Summary
              Text(
                isArabic ? chapter.summaryAr : chapter.summaryEn,
                style: TextStyle(
                  fontSize: 13,
                  color: Aya.textSecondary,
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),

              // Footer: Pages + Time + Action. A Wrap rather than a Row: the
              // three groups keep their order and their look, and when they do
              // not fit side by side on a narrow phone the action drops to its
              // own line instead of running off the card.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 6,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_stories_outlined,
                        size: 14,
                        color: Aya.gold,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          isArabic
                              ? 'ص ${chapter.bookStartPage} - ${chapter.bookEndPage} ($pageCount ص)'
                              : 'pp. ${chapter.bookStartPage} - ${chapter.bookEndPage} ($pageCount p)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.bodySmall?.color
                                ?.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isArabic
                            ? '${chapter.readTimeMinutes} د'
                            : '${chapter.readTimeMinutes} min',
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic ? 'قراءة الباب' : 'Read Chapter',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Aya.gold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isArabic ? Icons.chevron_left : Icons.chevron_right,
                        size: 16,
                        color: Aya.gold,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 3: TOOLS & GUIDES (المسائل والأدوات التفاعلية)
  // ---------------------------------------------------------------------------
  Widget _buildGuidesAndToolsTab(ThemeData theme, bool isArabic) {
    final topics = _filteredTopics;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBookHeroCard(theme, isArabic),
                const SizedBox(height: 18),
                Text(
                  isArabic ? 'أدوات فقهية تفاعلية' : 'Interactive Fiqh Tools',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildToolCard(
                        theme: theme,
                        title: isArabic ? 'مساعد سجود السهو' : 'Sujood as-Sahw',
                        subtitle: isArabic ? 'دليل الشك والنسيان' : 'Decision Wizard',
                        icon: Icons.flaky_rounded,
                        gradient: const [Aya.goldMid, Aya.panelBottom],
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SujoodSahwWizardScreen(
                                isEnglish: _isEnglish,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildToolCard(
                        theme: theme,
                        title: isArabic ? 'حاسبة الزكاة' : 'Zakah Calculator',
                        subtitle: isArabic ? 'نصاب الذهب والأموال' : 'Gold & Cash Nisab',
                        icon: Icons.calculate_outlined,
                        gradient: const [Aya.goldDim, Aya.goldDim],
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ZakatCalculatorScreen(
                                isEnglish: _isEnglish,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: isArabic
                        ? 'ابحث في أبواب الفقه والمسائل الشائعة...'
                        : 'Search fiqh topics, rulings, and FAQs...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: Aya.textSecondary,
                    ),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: theme.cardColor,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Category Filter Chips
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildCategoryChip(
                        id: 'all',
                        label: isArabic ? 'الكل' : 'All',
                        theme: theme,
                      ),
                      ...FiqhData.categories.map(
                        (c) => _buildCategoryChip(
                          id: c.id,
                          label: c.getTitle(isArabic),
                          theme: theme,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),

        // Topics List or Empty state
        if (topics.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 56,
                      color: theme.disabledColor,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isArabic
                          ? 'لم نجد نتائج مطابقة لبحثك'
                          : 'No matching fiqh topics found',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isArabic
                          ? 'جرب البحث بكلمات أخرى مثل: وضوء، سهو، قصر، صيام'
                          : 'Try searching for: wudu, sahw, travel, fasting, zakah',
                      style: TextStyle(
                        fontSize: 13,
                        color: Aya.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final topic = topics[index];
                  return _buildTopicCard(topic, theme, isArabic);
                },
                childCount: topics.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBookHeroCard(ThemeData theme, bool isArabic) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Aya.panelTop, Aya.panelTop],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Aya.gold.withValues(alpha: 0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Aya.ground.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _openFullBookReader,
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Aya.gold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Aya.gold.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.auto_stories,
                    color: Aya.gold,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Aya.gold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isArabic
                              ? 'الكتاب المعتمد • ٤٣٩ صفحة • ١٥ كتاباً'
                              : 'Canonical Book • 439 Pages • 15 Chapters',
                          style: const TextStyle(
                            color: Aya.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isArabic
                            ? 'كتاب الفقه الميسر'
                            : 'Al-Fiqh Al-Muyassar',
                        style: const TextStyle(
                          color: Aya.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isArabic
                            ? 'في ضوء الكتاب والسنة • قراءة كاملة مع الفهرس'
                            : 'In light of Quran & Sunnah • Full reader & TOC',
                        style: const TextStyle(
                          color: Aya.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Aya.textPrimary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isArabic ? Icons.chevron_left : Icons.chevron_right,
                    color: Aya.gold,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: LEARN (تعلّم)
  // Stage 2, الوضوء, then the prayers: the fard walkthrough and one card for
  // each non-fard prayer the data holds. Stages 1, 3 and 4 are planned and have
  // no entry here yet.
  // ---------------------------------------------------------------------------
  Widget _buildTeachingTab(ThemeData theme, bool isArabic) {
    final cards = <Widget>[
      _buildTeachingCard(theme, isArabic),
      const SizedBox(height: 18),
      _buildPrayerCoachCard(
        theme,
        isArabic,
        key: const Key('fiqh-prayer-coach'),
        steps: AzkarData.salahSteps,
        title: 'كيفية الصلاة',
        titleEn: 'How to pray',
        icon: Icons.accessibility_new,
      ),
    ];

    // Every other prayer the data holds, in the order the tab shows them. The
    // card takes the prayer's own name and its own steps from the data, so a
    // prayer with no steps has no card and nothing is invented here.
    for (final (group, icon) in _morePrayers) {
      final steps = AzkarData.salahStepsIn(group);
      if (steps.isEmpty) continue;
      cards.add(const SizedBox(height: 18));
      cards.add(
        _buildPrayerCoachCard(
          theme,
          isArabic,
          key: Key('fiqh-prayer-coach-$group'),
          steps: steps,
          title: steps.first.title,
          titleEn: steps.first.titleEn,
          icon: icon,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: cards,
    );
  }

  /// The non-fard prayers the learn tab walks, in display order. The group
  /// names are the data's own.
  static const List<(String, IconData)> _morePrayers = [
    ('janazah', Icons.local_florist_outlined),
    ('istikhara', Icons.explore_outlined),
    ('qiyam', Icons.nightlight_round),
    ('nawafil', Icons.add_circle_outline),
    ('kusuf', Icons.brightness_2_outlined),
  ];

  /// One prayer, one step per screen.
  ///
  /// The list and the name both come from the caller, so the same card opens
  /// the fard walkthrough or any other prayer, and the coach counts that
  /// prayer's own steps rather than a fixed list.
  Widget _buildPrayerCoachCard(
    ThemeData theme,
    bool isArabic, {
    required Key key,
    required List<SalahStep> steps,
    required String title,
    required String titleEn,
    required IconData icon,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SalahCoachScreen(
                steps: steps,
                title: title,
                titleEn: titleEn,
                isEnglish: _isEnglish,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Aya.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Aya.gold.withValues(alpha: 0.5)),
                ),
                child: Icon(
                  icon,
                  color: Aya.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? title : titleEn,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isArabic
                          ? 'خطوة واحدة في كل شاشة، ومعها مصدرها'
                          : 'One step per screen, each with its source',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Aya.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isArabic ? Icons.chevron_left : Icons.chevron_right,
                color: Aya.textTertiary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeachingCard(ThemeData theme, bool isArabic) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('fiqh-wudu-teaching'),
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => WuduTeachingScreen(isEnglish: _isEnglish),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Aya.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Aya.gold.withValues(alpha: 0.5)),
                ),
                child: const Icon(
                  Icons.water_drop_outlined,
                  color: Aya.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Aya.gold,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isArabic ? 'المرحلة ٢' : 'Stage 2',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Aya.ground,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isArabic
                                ? 'تعلّم الوضوء خطوة بخطوة'
                                : 'Learn wudu step by step',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isArabic
                          ? 'ستة فروض وثماني حركات، كل واحدة بمصدرها'
                          : 'Six obligatory parts, eight movements, each with its source',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Aya.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isArabic ? Icons.chevron_left : Icons.chevron_right,
                color: Aya.textTertiary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolCard({
    required ThemeData theme,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: gradient.first.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Aya.textPrimary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Aya.textPrimary, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Aya.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Aya.textSecondary,
                          fontSize: 10,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip({
    required String id,
    required String label,
    required ThemeData theme,
  }) {
    final isSelected = _selectedCategoryId == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        selected: isSelected,
        showCheckmark: false,
        label: Text(label),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Aya.ground : null,
        ),
        selectedColor: Aya.gold,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: isSelected
                ? Aya.gold
                : theme.dividerColor.withValues(alpha: 0.5),
          ),
        ),
        onSelected: (_) {
          setState(() {
            _selectedCategoryId = id;
          });
        },
      ),
    );
  }

  Widget _buildTopicCard(FiqhTopic topic, ThemeData theme, bool isArabic) {
    final category = FiqhData.getCategory(topic.categoryId);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Aya.ground.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FiqhTopicDetailScreen(
                topic: topic,
                storage: _storage,
                isEnglish: _isEnglish,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Aya.gold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      category.getTitle(isArabic),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Aya.gold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.access_time_rounded,
                    size: 13,
                    color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isArabic
                        ? '${topic.readTimeMinutes} د'
                        : '${topic.readTimeMinutes} min',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                topic.getTitle(isArabic),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                topic.getSummary(isArabic),
                style: TextStyle(
                  fontSize: 13,
                  color: Aya.textSecondary,
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    isArabic
                        ? '${topic.sections.length} فصول • ${topic.faqs.length} مسائل شائعة'
                        : '${topic.sections.length} sections • ${topic.faqs.length} FAQs',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.8),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    isArabic ? Icons.chevron_left : Icons.chevron_right,
                    size: 16,
                    color: Aya.gold,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
