import 'dart:math';
import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import '../services/storage_service.dart';
import '../services/database_service.dart';
import '../utils/text_helpers.dart';
import 'dart:async';
import 'surah_reader/surah_pager_screen.dart';
import '../theme/aya_design.dart';

class QuranScreen extends StatefulWidget {
  final StorageService storage;

  const QuranScreen({super.key, required this.storage});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  List<Surah> _surahList = [];
  List<Surah> _filteredSurahList = [];
  bool _isLoading = true;
  bool _hasError = false;
  final TextEditingController _searchController = TextEditingController();

  int _activeSearchTab = 0;
  List<Map<String, dynamic>> _ayahSearchResults = [];
  bool _isSearchingAyahs = false;
  String _ayahSearchError = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadSurahs();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSurahs() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final db = await DatabaseService.getInstance();
      final data = await db.getSurahs();
      final list = data.map((s) => Surah.fromJson(s)).toList();
      setState(() {
        _surahList = list;
        _filteredSurahList = list;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'فشل تحميل قائمة السور: $e',
            ),
          ),
        );
      }
    }
  }

  bool _isArabic(String text) {
    final arabicRegex = RegExp(r'[\u0600-\u06FF]');
    return arabicRegex.hasMatch(text);
  }

  Future<void> _searchAyahs(String query) async {
    if (query.trim().isEmpty) return;
    setState(() {
      _isSearchingAyahs = true;
      _ayahSearchError = '';
    });

    try {
      final db = await DatabaseService.getInstance();
      final results = await db.searchAyahs(query);
      if (mounted) {
        setState(() {
          _ayahSearchResults = results;
          _isSearchingAyahs = false;
          if (_filteredSurahList.isEmpty && results.isNotEmpty) {
            _activeSearchTab = 1;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSearchingAyahs = false;
          _ayahSearchError = "حدث خطأ أثناء البحث";
        });
      }
    }
  }

  void _filterSurahs(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredSurahList = _surahList;
        _activeSearchTab = 0;
        _ayahSearchResults.clear();
      });
      return;
    }

    final lower = query.toLowerCase();
    final cleanQuery = stripTashkeel(lower);
    setState(() {
      _filteredSurahList = _surahList.where((surah) {
        final cleanName = stripTashkeel(surah.name);
        return surah.englishName.toLowerCase().contains(lower) ||
            surah.englishNameTranslation.toLowerCase().contains(lower) ||
            cleanName.contains(cleanQuery) ||
            surah.name.contains(query) ||
            surah.number.toString() == query;
      }).toList();
    });

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      _searchAyahs(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = widget.storage.isDarkMode();
    // Opened as Scaffold(body: QuranScreen(...)) from the dashboard card and
    // twice from the more tab. Those Scaffolds carry no app bar, so nothing
    // insets the top and the search bar drew under the clock. The inset is
    // taken here, once, the way the azkar screen now does it; bottom is left
    // alone because the hosts already sit above the nav bar.
    return SafeArea(
      bottom: false,
      child: Column(
      children: [
        // Search Bar Container
        Padding(
          key: const Key('quran-toolbar'),
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchController,
            onChanged: _filterSurahs,
            style: const TextStyle(fontSize: 15),
            decoration: InputDecoration(
              hintText: 'ابحث عن اسم السورة أو رقمها...',
              prefixIcon: Icon(
                Icons.search,
                size: 20,
                color: Aya.gold,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _filterSurahs('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: theme.cardColor,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 0,
                horizontal: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Aya.gold.withValues(alpha: 0.15),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color:
                      (Theme.of(context).textTheme.bodyLarge?.color ??
                              Aya.textPrimary)
                          .withValues(alpha: 0.08),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Aya.gold),
              ),
            ),
          ),
        ),

        // Segmented Controls for Search Results
        if (_searchController.text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _activeSearchTab = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _activeSearchTab == 0
                            ? Aya.gold
                            : theme.cardColor,
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(12),
                        ),
                        border: Border.all(color: Aya.gold),
                      ),
                      child: Center(
                        child: Text(
                          "السور",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _activeSearchTab == 0
                                ? Aya.ground
                                : theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _activeSearchTab = 1),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _activeSearchTab == 1
                            ? Aya.gold
                            : theme.cardColor,
                        borderRadius: BorderRadius.horizontal(
                          right: Radius.circular(12),
                        ),
                        border: Border.all(color: Aya.gold),
                      ),
                      child: Center(
                        child: Text(
                          "الآيات",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _activeSearchTab == 1
                                ? Aya.ground
                                : theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Surah List Builder
        Expanded(
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(color: Aya.gold),
                )
              : _hasError
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Aya.danger,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "فشل تحميل قائمة السور",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Aya.primary,
                          foregroundColor: Aya.ground,
                        ),
                        onPressed: _loadSurahs,
                        child: Text(
                          "إعادة المحاولة",
                        ),
                      ),
                    ],
                  ),
                )
              : _activeSearchTab == 1
              ? _buildAyahSearchResults(theme, isDark)
              : _filteredSurahList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 48,
                        color: theme.disabledColor,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'لم يتم العثور على سورة مطابقة لبحثك',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  physics: BouncingScrollPhysics(),
                  itemCount: _filteredSurahList.length,
                  itemBuilder: (context, index) {
                    final surah = _filteredSurahList[index];
                    return _buildSurahTile(surah, theme, isDark);
                  },
                ),
        ),
      ],
      ),
    );
  }

  Widget _buildSurahTile(Surah surah, ThemeData theme, bool isDark) {
    return Card(
      color: theme.cardColor,
      elevation: 0,
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        // 20 on the badge side so the octagon stops touching the card edge.
        contentPadding: EdgeInsetsDirectional.only(
          start: 20,
          end: 16,
          top: 8,
          bottom: 8,
        ),
        leading: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: pi / 4,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    border: Border.all(color: Aya.hairline, width: 1),
                  ),
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  border: Border.all(color: Aya.hairline, width: 1),
                ),
              ),
              // The numeral stays quiet: the surah name is the gold element
              // on this row, not the badge.
              Text(
                surah.number.toString(),
                style: TextStyle(
                  color: Aya.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        title: Text(
          // The name is drawn twice on this row: plain here, and in the script
          // face in gold. Only the marks come off, not the letters.
          surah.name.replaceAll(
            RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06ED\u0640]'),
            '',
          ),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: Aya.textPrimary,
          ),
        ),
        subtitle: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 4,
          children: [
            Text(
              surah.revelationType.toLowerCase() == 'meccan'
                  ? 'مكية'
                  : 'مدنية',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Aya.textSecondary,
              ),
            ),
            Icon(Icons.circle, size: 4, color: theme.dividerColor),
            Text(
              "${surah.numberOfAyahs} ${'آيات'}",
              style: TextStyle(
                fontSize: 10,
                color: Aya.textSecondary,
              ),
            ),
            Icon(Icons.circle, size: 4, color: theme.dividerColor),
            Text(
              "${'الجزء'} ${surah.startingJuz} • ${'الحزب'} ${surah.startingHizb}",
              style: TextStyle(
                fontSize: 10,
                color: Aya.textSecondary,
              ),
            ),
          ],
        ),
        trailing: Hero(
          tag: 'surah_name_${surah.number}',
          child: Material(
            color: Colors.transparent,
            child: Text(
              surah.name,
              style: Aya.name(
                TextStyle(
                  color: Aya.gold,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SurahPagerScreen(
                initialSurah: surah,
                storage: widget.storage,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAyahSearchResults(ThemeData theme, bool isDark) {
    if (_isSearchingAyahs) {
      return Center(
        child: CircularProgressIndicator(color: Aya.gold),
      );
    }
    if (_ayahSearchError.isNotEmpty) {
      return Center(
        child: Text(
          _ayahSearchError,
          style: TextStyle(color: Aya.danger, fontSize: 16),
        ),
      );
    }
    if (_ayahSearchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 48, color: theme.disabledColor),
            const SizedBox(height: 12),
            Text(
              "لا توجد نتائج",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: _ayahSearchResults.length,
      itemBuilder: (context, index) {
        final match = _ayahSearchResults[index];
        final String surahName = match['surah_name'] ?? '';
        final String englishName = match['surah_englishName'] ?? '';
        final int numberInSurah = match['ayah_number'] ?? 0;
        final bool isArabicSearch = _isArabic(_searchController.text);
        // The stored text can carry the basmala at the head of ayah 1. The
        // reader strips it before drawing, so a hit must strip it too rather
        // than present the basmala as part of the ayah.
        final String storedArabic = (match['text_arabic'] ?? '') as String;
        final String rawText = isArabicSearch
            ? Ayah.cleanBasmalah(
                storedArabic,
                numberInSurah,
                (match['global_number'] as int?) ?? 0,
              )
            : (match['text_english'] ?? '');
        final String? snippet = isArabicSearch
            ? null
            : (match['snippet_english'] as String?);
        final String displayText = (snippet != null && snippet.contains('<mark>'))
            ? snippet
            : rawText;
        final int surahNumber = match['surah_number'] ?? 1;

        return Card(
          color: theme.cardColor,
          elevation: 0,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            title: Text.rich(
              TextSpan(
                children: parseMarkedSpans(
                  displayText,
                  baseStyle: TextStyle(
                    fontFamily: isArabicSearch ? Aya.mushafFamily : null,
                    fontFamilyFallback:
                        isArabicSearch ? Aya.mushafFallback : null,
                    // Same floor as the reader: below it the marks run together.
                    fontSize: isArabicSearch
                        ? (18 * Aya.mushafScale < Aya.mushafMinSize
                              ? Aya.mushafMinSize
                              : 18 * Aya.mushafScale)
                        : 15,
                    height: isArabicSearch ? Aya.mushafLineHeight : 1.6,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                  highlightColor: Aya.gold,
                ),
              ),
              textDirection: _isArabic(rawText)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text(
                "$surahName - الآية $numberInSurah",
                style: TextStyle(
                  color: Aya.gold,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            onTap: () {
              // Find the Surah object
              Surah? targetSurah;
              try {
                targetSurah = _surahList.firstWhere(
                  (s) => s.number == surahNumber,
                );
              } catch (_) {}

              if (targetSurah != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SurahPagerScreen(
                      initialSurah: targetSurah!,
                      storage: widget.storage,
                      initialAyahNumber: numberInSurah,
                    ),
                  ),
                );
              }
            },
          ),
        );
      },
    );
  }
}
