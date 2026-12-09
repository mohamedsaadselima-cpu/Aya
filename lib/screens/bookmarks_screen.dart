import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import '../services/api_service.dart';
import 'surah_reader/surah_pager_screen.dart';
import '../theme/aya_design.dart';

/// The reader's Quran bookmarks.
///
/// The hadith tab that used to sit beside this list is gone with the hadith
/// section: a saved hadith can no longer be opened, so the stored list is
/// dropped once in [StorageService] and never shown.
class BookmarksScreen extends StatefulWidget {
  final StorageService storage;

  const BookmarksScreen({super.key, required this.storage});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  List<Map<String, dynamic>> _quranBookmarks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  Future<void> _loadBookmarks() async {
    final quran = await widget.storage.getBookmarks();

    if (mounted) {
      setState(() {
        _quranBookmarks = quran;
        _isLoading = false;
      });
    }
  }

  void _removeQuranBookmark(int surahNum, int ayahNum) async {
    await widget.storage.removeBookmark(surahNum, ayahNumber: ayahNum);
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

  Widget _buildQuranList(ThemeData theme) {
    if (_quranBookmarks.isEmpty) {
      return Center(
        child: Text(
          TranslationService.isArabic
              ? "لا توجد علامات مرجعية"
              : "No Quran bookmarks",
          style: TextStyle(color: theme.textTheme.bodyMedium?.color),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _quranBookmarks.length,
      itemBuilder: (context, index) {
        final b = _quranBookmarks[index];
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
              TranslationService.isArabic ? "الآية $aNum" : "Ayah $aNum",
              style: TextStyle(color: theme.textTheme.bodyMedium?.color),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Aya.danger),
              onPressed: () => _removeQuranBookmark(sNum, aNum),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          TranslationService.isArabic ? "العلامات المرجعية" : "Bookmarks",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildQuranList(theme),
    );
  }
}
