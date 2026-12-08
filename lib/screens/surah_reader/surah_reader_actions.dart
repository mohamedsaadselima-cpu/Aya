part of 'surah_reader_screen.dart';

extension SurahReaderActions on _SurahReaderScreenState {
  static String _normalizeDefaultTafsirId(String raw) {
    if (raw == 'ar.miqbas') return 'ar.ibnkathir';
    if (raw == 'en.maududi') return 'en.maarif';
    return raw.isEmpty ? 'ar.muyassar' : raw;
  }

  void _showTafseerDialog(Ayah ayah) {
    final Map<String, String> loadedTafsirs = {};
    final Set<String> loadingTafsirs = {};
    final Set<String> failedTafsirs = {};
    final activeTafsirId = _normalizeDefaultTafsirId(
      widget.storage.getString('default_tafsir', defaultValue: 'ar.muyassar'),
    );
    if (ayah.tafseer.trim().isNotEmpty) {
      loadedTafsirs[activeTafsirId] = ayah.tafseer;
    }

    String selectedLang = TranslationService.isArabic ? 'ar' : 'en'; // 'ar' or 'en'

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final isAr = TranslationService.isArabic;
        final theme = Theme.of(context);

        return StatefulBuilder(
          builder: (context, sheetSetState) {
            final filteredTafsirs = availableTafsirs
                .where((e) => e.language == selectedLang)
                .toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.80,
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Modal Title Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${_currentSurah.name} - ${isAr ? 'آية' : 'Ayah'} ${ayah.numberInSurah}",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          Text(
                            isAr ? 'التفاسير المتاحة' : 'Available Tafsirs',
                            style: TextStyle(
                              fontSize: 12,
                              color: Aya.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Language Filter Bar (Arabic | English)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: Text(isAr ? 'العربية' : 'Arabic'),
                        selected: selectedLang == 'ar',
                        selectedColor: Aya.gold,
                        onSelected: (val) {
                          if (val) sheetSetState(() => selectedLang = 'ar');
                        },
                      ),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('English'),
                        selected: selectedLang == 'en',
                        selectedColor: Aya.gold,
                        onSelected: (val) {
                          if (val) sheetSetState(() => selectedLang = 'en');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Vertical List of Editions
                  Expanded(
                    child: ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: filteredTafsirs.length,
                      itemBuilder: (context, idx) {
                        final edition = filteredTafsirs[idx];
                        final hasLoaded = loadedTafsirs.containsKey(edition.identifier);
                        final hasFailed = failedTafsirs.contains(edition.identifier);

                        if (!hasLoaded &&
                            !hasFailed &&
                            !loadingTafsirs.contains(edition.identifier)) {
                          loadingTafsirs.add(edition.identifier);
                          // Fetch once per edition without re-triggering on rebuild
                          ApiService.fetchTafsirTextForAyah(
                            edition.identifier,
                            _currentSurah.number,
                            ayah.numberInSurah,
                          ).then((text) {
                            loadingTafsirs.remove(edition.identifier);
                            final isOfflineFallback =
                                text.startsWith('Tafsir for this verse is unavailable offline') ||
                                text.startsWith('التفسير غير متوفر لهذه الآية دون إنترنت');
                            if (context.mounted) {
                              sheetSetState(() {
                                if (isOfflineFallback) {
                                  failedTafsirs.add(edition.identifier);
                                }
                                loadedTafsirs[edition.identifier] = text;
                              });
                            }
                          }).catchError((_) {
                            loadingTafsirs.remove(edition.identifier);
                            if (context.mounted) {
                              sheetSetState(() {
                                failedTafsirs.add(edition.identifier);
                              });
                            }
                          });
                        }

                        final tafsirText = loadedTafsirs[edition.identifier] ?? '';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Aya.gold.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Edition Header
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Aya.gold.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Aya.gold.withValues(alpha: 0.5),
                                        ),
                                      ),
                                      child: Text(
                                        edition.language.toUpperCase(),
                                        style: const TextStyle(
                                          color: Aya.gold,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        edition.language == 'en'
                                            ? edition.name
                                            : (isAr ? edition.name : edition.mufassirEn),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  edition.language == 'en'
                                      ? edition.mufassirEn
                                      : (isAr ? edition.mufassir : edition.mufassirEn),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Aya.textSecondary,
                                  ),
                                ),
                                const Divider(height: 16),
                                if (!hasLoaded && !hasFailed)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12.0),
                                    child: Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Aya.gold,
                                        ),
                                      ),
                                    ),
                                  )
                                else ...[
                                  Text(
                                    tafsirText.isNotEmpty
                                        ? tafsirText
                                        : (isAr
                                              ? 'التفسير غير متوفر لهذه الآية'
                                              : 'Tafsir not available'),
                                    textDirection: edition.language == 'en'
                                        ? TextDirection.ltr
                                        : TextDirection.rtl,
                                    style: Aya.scripture(
                                      tafsirText,
                                      TextStyle(
                                        fontSize: 14,
                                        height: 1.8,
                                        color: theme.textTheme.bodyLarge?.color,
                                      ),
                                      isArabic: edition.language != 'en',
                                    ),
                                  ),
                                  if (hasFailed)
                                    Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: TextButton.icon(
                                        onPressed: () {
                                          sheetSetState(() {
                                            failedTafsirs.remove(edition.identifier);
                                            loadedTafsirs.remove(edition.identifier);
                                          });
                                        },
                                        icon: const Icon(Icons.refresh, size: 16, color: Aya.gold),
                                        label: Text(
                                          isAr ? 'إعادة المحاولة' : 'Retry',
                                          style: const TextStyle(color: Aya.gold),
                                        ),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _shareAyahAsImage(Ayah ayah) {
    final fontFamily = _getArabicTextStyle(22).fontFamily ?? Aya.mushafFamily;
    showDialog(
      context: context,
      builder: (ctx) => ShareAyahDialog(
        ayah: ayah,
        surahName: _currentSurah.name,
        surahNumber: _currentSurah.number,
        fontFamily: fontFamily,
      ),
    );
  }

  void _shareSelectedAyahsAsImage() {
    if (_selectedAyahs.isEmpty) return;
    final sorted = _selectedAyahs.toList()..sort();
    final selectedAyahsList = _ayahList
        .where((a) => sorted.contains(a.numberInSurah))
        .toList();
    final fontFamily = _getArabicTextStyle(22).fontFamily ?? Aya.mushafFamily;

    showDialog(
      context: context,
      builder: (ctx) => ShareAyahDialog(
        ayahs: selectedAyahsList,
        surahName: _currentSurah.name,
        surahNumber: _currentSurah.number,
        fontFamily: fontFamily,
      ),
    );
  }

  void _scrollToAyah(int ayahNum) {
    if (!mounted) return;

    final currentSequence = ++_scrollToAyahSequence;

    void performSearch(int attempt, double currentGuess) {
      if (!mounted || _scrollToAyahSequence != currentSequence) return;

      if (!_scrollController.hasClients) {
        if (attempt < 20) {
          Future.delayed(
            const Duration(milliseconds: 100),
            () => performSearch(attempt + 1, currentGuess),
          );
        }
        return;
      }

      final key = _readingMode == 'continuous'
          ? _pageKeys[(ayahNum - 1) ~/ 5]
          : _ayahKeys[ayahNum];

      if (key != null && key.currentContext != null) {
        Scrollable.ensureVisible(
          key.currentContext!,
          duration: Duration.zero,
          alignment: 0.0,
        );
        return;
      }

      if (attempt >= 20) return;

      final totalItemCount = _readingMode == 'continuous'
          ? (_ayahList.length / 5).ceil()
          : _ayahList.length + 1; // +1 for bismillah header
      final targetIndex = _readingMode == 'continuous'
          ? ((ayahNum - 1) ~/ 5)
          : ayahNum; // index 0 is bismillah, ayah 1 is index 1

      if (totalItemCount > 0) {
        final maxScroll = _scrollController.position.maxScrollExtent;
        currentGuess = maxScroll > 0
            ? ((targetIndex / totalItemCount) * maxScroll)
                .clamp(0.0, maxScroll)
            : currentGuess + 600;
        _scrollController.jumpTo(currentGuess);
      }

      Future.delayed(
        const Duration(milliseconds: 50),
        () => performSearch(attempt + 1, currentGuess),
      );
    }

    performSearch(0, 0);
  }

  void _changeFontSize(double delta) {
    updateState(() {
      _fontSizeMultiplier = (_fontSizeMultiplier + delta).clamp(Aya.mushafMinMultiplier, 1.8);
    });
  }

  void _showAyahActionSheet(Ayah ayah) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                TranslationService.isArabic
                    ? "${_currentSurah.name} : الآية ${ayah.numberInSurah}"
                    : "${_currentSurah.englishName} : Verse ${ayah.numberInSurah}",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(
                  Icons.play_circle_outline,
                  color: Aya.gold,
                ),
                title: Text(TranslationService.t('play_recitation')),
                onTap: () {
                  Navigator.pop(context);
                  final idx = _ayahList.indexOf(ayah);
                  _playAudioWithDisclaimer(ayahIndex: idx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.menu_book, color: Aya.gold),
                title: Text(TranslationService.isArabic ? "التفسير" : "Tafsir"),
                onTap: () {
                  Navigator.pop(context);
                  _showTafseerDialog(ayah);
                },
              ),
              ListTile(
                leading: Icon(
                  _isBookmarked && _bookmarkedAyahNumber == ayah.numberInSurah
                      ? Icons.bookmark
                      : Icons.bookmark_outline,
                  color: Aya.gold,
                ),
                title: Text(
                  _isBookmarked && _bookmarkedAyahNumber == ayah.numberInSurah
                      ? (TranslationService.isArabic
                            ? "إزالة العلامة"
                            : "Remove Bookmark")
                      : TranslationService.t('bookmark_verse'),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _bookmarkAyah(ayah.numberInSurah);
                },
              ),
              ListTile(
                leading: const Icon(Icons.share, color: Aya.gold),
                title: Text(
                  TranslationService.isArabic ? "مشاركة كنص" : "Share Text",
                ),
                onTap: () {
                  Navigator.pop(context);
                  final ref =
                      '${_currentSurah.englishName} ${_currentSurah.number}:${ayah.numberInSurah}';
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          '${normaliseQuranicMarksForSharing(ayah.text)}\n\n${cleanTranslationText(ayah.translation)}\n\n— $ref • Aya App',
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined, color: Aya.gold),
                title: Text(
                  TranslationService.isArabic ? "مشاركة كصورة" : "Share as Image",
                ),
                onTap: () {
                  Navigator.pop(context);
                  _shareAyahAsImage(ayah);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy, color: Aya.gold),
                title: Text(TranslationService.t('copy_verse')),
                onTap: () {
                  Navigator.pop(context);
                  copyAyahToClipboard(ayah.text);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(TranslationService.t('verse_copied')),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _toggleAyahSelection(int num) {
    updateState(() {
      if (_selectedAyahs.contains(num)) {
        if (_selectedAyahs.length == 1) {
          _selectedAyahs.clear();
        } else {
          final sorted = _selectedAyahs.toList()..sort();
          final min = sorted.first;
          final max = sorted.last;
          if (num == min) {
            _selectedAyahs.remove(min);
          } else if (num == max) {
            _selectedAyahs.remove(max);
          } else {
            // Internal ayah tapped: compare left chunk [min..num-1] vs right chunk [num+1..max].
            // Remove the smaller chunk (and num) so the larger contiguous chunk stays selected.
            final leftLen = num - min;
            final rightLen = max - num;
            if (leftLen < rightLen) {
              // Left chunk is smaller -> remove [min..num]
              for (int i = min; i <= num; i++) {
                _selectedAyahs.remove(i);
              }
            } else {
              // Right chunk is smaller or equal -> remove [num..max]
              for (int i = num; i <= max; i++) {
                _selectedAyahs.remove(i);
              }
            }
          }
        }
      } else if (_selectedAyahs.isEmpty) {
        _selectedAyahs.add(num);
      } else {
        // Fill the gap: select all ayahs between current min/max and new ayah
        final currentMin = _selectedAyahs.reduce((a, b) => a < b ? a : b);
        final currentMax = _selectedAyahs.reduce((a, b) => a > b ? a : b);
        final newMin = num < currentMin ? num : currentMin;
        final newMax = num > currentMax ? num : currentMax;
        for (int i = newMin; i <= newMax; i++) {
          _selectedAyahs.add(i);
        }
      }
    });
  }

  void _clearAyahSelection() {
    updateState(() {
      _selectedAyahs.clear();
    });
  }

  /// A contiguous run reads as a range; a selection with gaps is listed, so a
  /// copied or shared block never claims ayat the reader did not pick.
  String _selectionRefLabel(List<int> sorted) {
    if (sorted.isEmpty) return '';
    var contiguous = true;
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] != sorted[i - 1] + 1) {
        contiguous = false;
        break;
      }
    }
    return contiguous ? '${sorted.first}-${sorted.last}' : sorted.join('، ');
  }

  void _copySelectedAyahsText() {
    if (_selectedAyahs.isEmpty) return;
    final sorted = _selectedAyahs.toList()..sort();
    final selectedTextList = _ayahList
        .where((a) => sorted.contains(a.numberInSurah))
        .map((a) => "${normaliseQuranicMarksForSharing(a.text)} ﴿${a.numberInSurah}﴾")
        .join("\n");
    final ref = "${_currentSurah.name} (${_selectionRefLabel(sorted)})";
    Clipboard.setData(ClipboardData(text: "$selectedTextList\n\n— $ref"));
    _clearAyahSelection();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          TranslationService.isArabic
              ? "تم نسخ الآيات المحددة"
              : "Selected verses copied",
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _shareSelectedAyahsText() {
    if (_selectedAyahs.isEmpty) return;
    final isAr = TranslationService.isArabic;
    final sorted = _selectedAyahs.toList()..sort();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.image_outlined, color: Aya.gold),
                title: Text(isAr ? "مشاركة كصورة" : "Share as Image"),
                onTap: () {
                  Navigator.pop(ctx);
                  _shareSelectedAyahsAsImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.article_outlined, color: Aya.gold),
                title: Text(isAr ? "مشاركة كنص" : "Share as Text"),
                onTap: () {
                  Navigator.pop(ctx);
                  final selectedTextList = _ayahList
                      .where((a) => sorted.contains(a.numberInSurah))
                      .map((a) => "${normaliseQuranicMarksForSharing(a.text)} ﴿${a.numberInSurah}﴾")
                      .join("\n");
                  final ref = "${_currentSurah.name} (${_selectionRefLabel(sorted)})";
                  SharePlus.instance.share(
                    ShareParams(text: "$selectedTextList\n\n— $ref • Al Nada"),
                  );
                  _clearAyahSelection();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
