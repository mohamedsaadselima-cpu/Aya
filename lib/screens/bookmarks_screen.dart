import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../services/api_service.dart';
import 'surah_reader/surah_pager_screen.dart';
import '../theme/aya_design.dart';

/// The reader's saved bookmarks.
///
/// The hadith section is gone, but a reader who saved hadiths keeps their
/// list: those cards are shown as no longer available, and only the reader
/// can remove one. Nothing is deleted on their behalf.
class BookmarksScreen extends StatefulWidget {
  final StorageService storage;

  const BookmarksScreen({super.key, required this.storage});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List<Map<String, dynamic>> _quranBookmarks = [];
  List<Map<String, dynamic>> _hadithBookmarks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  static String _hadithKey(Map<String, dynamic> b) {
    final bookId = b['bookId']?.toString() ?? '';
    final number = b['number']?.toString() ?? '';
    if (bookId.isNotEmpty && number.isNotEmpty) return '$bookId:$number';
    return jsonEncode(b);
  }

  Future<void> _loadBookmarks() async {
    final quran = await widget.storage.getBookmarks();
    final List<String> hadithStrings =
        widget.storage.getStringList('hadith_bookmarks') ?? const <String>[];

    final seenKeys = <String>{};
    final hadith = <Map<String, dynamic>>[];
    for (final str in hadithStrings) {
      try {
        final decoded = jsonDecode(str) as Map<String, dynamic>;
        if (decoded.isEmpty) continue;
        if (seenKeys.add(_hadithKey(decoded))) hadith.add(decoded);
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _quranBookmarks = quran;
        _hadithBookmarks = hadith;
        _isLoading = false;
      });
    }
  }

  void _removeQuranBookmark(int surahNum, int ayahNum) async {
    await widget.storage.removeBookmark(surahNum, ayahNumber: ayahNum);
    await _loadBookmarks();
  }

  /// The reader removes their own saved hadith. This is the only path that
  /// deletes one.
  void _removeHadithBookmark(Map<String, dynamic> b) async {
    final List<String> current = List<String>.from(
      widget.storage.getStringList('hadith_bookmarks') ?? const <String>[],
    );
    final targetKey = _hadithKey(b);
    current.removeWhere((str) {
      try {
        return _hadithKey(jsonDecode(str) as Map<String, dynamic>) == targetKey;
      } catch (_) {
        return false;
      }
    });
    await widget.storage.setStringList('hadith_bookmarks', current);
    await _loadBookmarks();
  }

  void _navigateToQuranBookmark(int surahNum, int ayahNum) async {
    try {
      final surahs = await ApiService.fetchSurahList();
      final surah = surahs.firstWhere((s) => s.number == surahNum);

      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SurahPagerScreen(
              initialSurah: surah,
              storage: widget.storage,
              initialAyahNumber: ayahNum,
            ),
          ),
        );
        await _loadBookmarks();
      }
    } catch (_) {}
  }

  Widget _buildHadithCard(ThemeData theme, Map<String, dynamic> b) {
    final book = (b['bookAr'] ?? b['book'] ?? '').toString();
    final number = b['number']?.toString() ?? '';
    // The bookmark was written with the hadith's own text in it. It used to be
    // thrown away and the card said «غير متوفر حالياً» instead, which told a
    // reader their saved hadith was gone when it was right there in the record.
    final String hadithText = (b['text'] ?? '').toString().trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: theme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    number.isEmpty ? book : '$book · حديث $number',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    color: Aya.danger,
                    size: 20,
                  ),
                  onPressed: () => _removeHadithBookmark(b),
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  tooltip: 'إزالة العلامة',
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (hadithText.isNotEmpty)
              Text(
                hadithText,
                textDirection: TextDirection.rtl,
                style: Aya.scripture(
                  hadithText,
                  TextStyle(
                    color: theme.textTheme.bodyLarge?.color,
                    fontSize: 16,
                    height: 1.9,
                  ),
                ),
              )
            else
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 14,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      // Only bookmarks saved before the text was kept with
                      // them land here, and they say exactly that instead of
                      // claiming the hadith is unavailable.
                      'هذه العلامة محفوظة بمرجعها فقط، بدون نص الحديث',
                      style: TextStyle(
                        color: theme.textTheme.bodyMedium?.color,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuranCard(ThemeData theme, Map<String, dynamic> b) {
    final sName = b['surahName'] ?? '';
    final sNum = b['surahNumber'] ?? 1;
    final aNum = b['ayahNumber'] ?? 1;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: theme.cardColor,
      child: ListTile(
        onTap: () => _navigateToQuranBookmark(sNum, aNum),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
          child: Icon(Icons.menu_book, color: theme.colorScheme.primary, size: 20),
        ),
        title: Text(
          sName,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.textTheme.bodyLarge?.color,
          ),
        ),
        subtitle: Text(
          "الآية $aNum",
          style: TextStyle(color: theme.textTheme.bodyMedium?.color),
        ),
        trailing: IconButton(
          icon: Icon(Icons.delete_outline, color: Aya.danger),
          onPressed: () => _removeQuranBookmark(sNum, aNum),
        ),
      ),
    );
  }

  Widget _buildList(ThemeData theme) {
    if (_quranBookmarks.isEmpty && _hadithBookmarks.isEmpty) {
      return Center(
        child: Text(
          "لا توجد علامات مرجعية",
          style: TextStyle(color: theme.textTheme.bodyMedium?.color),
        ),
      );
    }

    final rows = <Widget>[];
    if (_hadithBookmarks.isNotEmpty) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'علامات لم تعد متاحة',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyMedium?.color,
              fontSize: 13,
            ),
          ),
        ),
      );
      for (final b in _hadithBookmarks) {
        rows.add(_buildHadithCard(theme, b));
      }
      if (_quranBookmarks.isNotEmpty) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(
              'علامات القرآن',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyMedium?.color,
                fontSize: 13,
              ),
            ),
          ),
        );
      }
    }
    for (final b in _quranBookmarks) {
      rows.add(_buildQuranCard(theme, b));
    }

    return ListView(padding: const EdgeInsets.all(16), children: rows);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "العلامات المرجعية",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildList(theme),
    );
  }
}
