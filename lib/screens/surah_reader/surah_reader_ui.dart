part of 'surah_reader_screen.dart';

extension SurahReaderUi on _SurahReaderScreenState {
  Widget _buildHizbDivider(int hizb, int juz) {
    if (hizb == 0 && juz == 0) return const SizedBox.shrink();

    final text = hizb == 0 ? "${'الجزء'} $juz" : "${'الحزب'} $hizb";
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Row(
        children: [
          // ignore: deprecated_member_use
          Expanded(
            child: Divider(
              color: Aya.gold.withValues(alpha: 0.3),
              thickness: 1,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                // ignore: deprecated_member_use
                color: Aya.gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                // ignore: deprecated_member_use
                border: Border.all(
                  color: Aya.gold.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: Aya.gold,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          // ignore: deprecated_member_use
          Expanded(
            child: Divider(
              color: Aya.gold.withValues(alpha: 0.3),
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  /// The mushaf's own header, not a card: the juz sits on the right and the
  /// surah name on the left, the way a printed page carries them. The English
  /// name and the ayah count are gone - they are not part of a mushaf page.
  /// The mushaf band: a rounded cartouche in the app's own gold on cream,
  /// drawn rather than painted as an image, so it scales with the page and
  /// never touches the text it holds.
  Widget _mushafBand({
    required Widget child,
    required bool isDark,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 10,
    ),
  }) {
    return CustomPaint(
      painter: _MushafBandPainter(
        fill: Aya.bandFill,
        // ignore: deprecated_member_use
        border: Aya.gold.withValues(alpha: 0.45),
      ),
      child: Padding(padding: padding, child: child),
    );
  }

  Widget _buildSurahHeaderBanner(ThemeData theme, bool isDark) {
    final int juz = _ayahList.isNotEmpty ? _ayahList.first.juz : 1;
    final int hizb = _ayahList.isNotEmpty ? _ayahList.first.hizb : 0;
    final int page = _ayahList.isNotEmpty ? _ayahList.first.page : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      child: _mushafBand(
        isDark: isDark,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          children: [
            Row(
              children: [
                // The stored name already begins with «سُورَةُ», so it is drawn
                // once: the band used to read «سورة سورة البقرة».
                Text(
                  _currentSurah.name,
                  style: Aya.kufi(15, weight: 600, color: Aya.gold),
                ),
                const Spacer(),
                // Hizb and juz, both read from the ayah that is on screen, so a
                // reader in the middle of a surah is told where they are rather
                // than where the surah started. The seed carries both per ayah.
                if (hizb > 0)
                  ValueListenableBuilder<int>(
                    valueListenable: _visibleHizbNotifier,
                    builder: (context, visibleHizb, _) => Text(
                      'الحزب ${toArabicDigits(visibleHizb > 0 ? visibleHizb : hizb)}',
                      style: Aya.kufi(12, weight: 400, color: Aya.textTertiary),
                    ),
                  ),
                if (hizb > 0) const SizedBox(width: 10),
                ValueListenableBuilder<int>(
                  valueListenable: _visibleJuzNotifier,
                  builder: (context, visibleJuz, _) => Text(
                    'الجزء ${toArabicDigits(visibleJuz > 0 ? visibleJuz : juz)}',
                    style: Aya.kufi(13, weight: 400, color: Aya.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(height: 1, color: Aya.hairline),
            const SizedBox(height: 2),
            if (page > 0)
              ValueListenableBuilder<int>(
                valueListenable: _visiblePageNotifier,
                builder: (context, visiblePage, _) => Text(
                  'صفحة ${toArabicDigits(visiblePage > 0 ? visiblePage : page)}',
                  style: Aya.sans(10, weight: 400, color: Aya.textTertiary),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAyahCard(Ayah ayah, ThemeData theme, AudioPlayState playState) {
    final isDark = theme.brightness == Brightness.dark;
    final key = _ayahKeys.putIfAbsent(ayah.numberInSurah, () => GlobalKey());
    final isBookmarked = _bookmarkedAyahNumber == ayah.numberInSurah;
    final isPlaying =
        playState.isPlaying &&
        playState.surahNum == _currentSurah.number &&
        playState.ayahNum == ayah.numberInSurah;
    final isHighlighted = isBookmarked || isPlaying;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      key: key,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isPlaying
            // ignore: deprecated_member_use
            ? Aya.gold.withValues(alpha: isDark ? 0.18 : 0.12)
            : theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHighlighted
              ? Aya.gold
              // ignore: deprecated_member_use
              : Aya.gold.withValues(alpha: 0.12),
          width: isHighlighted ? 2.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isHighlighted
                // ignore: deprecated_member_use
                ? Aya.gold.withValues(alpha: 0.08)
                // ignore: deprecated_member_use
                : Theme.of(
                    context,
                  ).shadowColor.withValues(alpha: isDark ? 0.15 : 0.02),
            blurRadius: 8,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(
                color: isHighlighted ? Aya.gold : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isBookmarked
                          // ignore: deprecated_member_use
                          ? Aya.gold.withValues(alpha: 0.15)
                          : theme.dividerColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      localizeReference(
                        "${_currentSurah.number}:${ayah.numberInSurah}",
                      ),
                      style: TextStyle(
                        color: Aya.gold,
                        fontSize: 11,
                        fontWeight: isBookmarked
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.menu_book_outlined,
                          size: 20,
                          color: Aya.gold,
                        ),
                        onPressed: () {
                          _showTafseerDialog(ayah);
                        },
                        tooltip: 'قراءة التفسير',
                      ),
                      IconButton(
                        icon: Icon(
                          isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                          size: 20,
                          color: Aya.gold,
                        ),
                        onPressed: () {
                          _bookmarkAyah(ayah.numberInSurah);
                        },
                        tooltip: 'حفظ علامة للآية',
                      ),
                      IconButton(
                        icon:
                            (playState.isLoading &&
                                playState.surahNum == _currentSurah.number &&
                                playState.ayahNum == ayah.numberInSurah)
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: isDark
                                      ? Aya.gold
                                      : theme.colorScheme.primary,
                                ),
                              )
                            : Icon(
                                Icons.play_circle_outline,
                                size: 20,
                                color: isDark
                                    ? Aya.gold
                                    : theme.colorScheme.primary,
                              ),
                        onPressed: () {
                          _playAudioWithDisclaimer(
                            ayahIndex: _ayahList.indexOf(ayah),
                          );
                        },
                        tooltip: 'تشغيل تلاوة الآية',
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  if (_isHifzMode) {
                    _toggleAyahMasking(ayah.numberInSurah);
                  }
                },
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(
                      sigmaX:
                          (_isHifzMode &&
                              !_unmaskedAyahs.contains(ayah.numberInSurah))
                          ? 7.5
                          : 0.0,
                      sigmaY:
                          (_isHifzMode &&
                              !_unmaskedAyahs.contains(ayah.numberInSurah))
                          ? 7.5
                          : 0.0,
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: TajweedService.buildSpans(
                          text: ayah.text,
                          baseStyle: _getArabicTextStyle(
                            22 * _fontSizeMultiplier,
                            height: 2.1,
                            fontWeight: FontWeight.bold,
                          ),
                          context: context,
                          isEnabled:
                              _isTajweedEnabled && _quranScriptType == 'hafs',
                        ),
                      ),
                      textDirection: TextDirection.rtl,
                      textAlign: kMushafLineAlign,
                    ),
                  ),
                ),
              ),
              if (_readingMode == 'translation') ...[
                const SizedBox(height: 12),
                Divider(color: theme.dividerColor, height: 1),
                const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final isRtl =
                        _translationEdition.startsWith('ur.') ||
                        _translationEdition.startsWith('ar.');
                    final text = cleanTranslationText(ayah.translation);
                    final ink = theme.textTheme.bodyMedium?.color?.withValues(
                      alpha: 0.85,
                    );
                    return Text(
                      text,
                      textDirection: isRtl
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      textAlign: isRtl ? TextAlign.right : TextAlign.left,
                      style: isRtl
                          ? Aya.scripture(
                              text,
                              TextStyle(
                                fontSize: 15 * _fontSizeMultiplier,
                                color: ink,
                                height: 1.7,
                              ),
                            )
                          : TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14 * _fontSizeMultiplier,
                              color: ink,
                              height: 1.5,
                            ),
                    );
                  },
                ),
              ] else if (_readingMode == 'tafseer') ...[
                const SizedBox(height: 12),
                Divider(color: theme.dividerColor, height: 1),
                const SizedBox(height: 8),
                Text(
                  ayah.tafseer.isNotEmpty
                      ? ayah.tafseer
                      : ('التفسير غير متوفر حالياً لهذه الآية.'),
                  textDirection: TextDirection.rtl,
                  style: _getArabicTextStyle(
                    16 * _fontSizeMultiplier,
                    height: 1.8,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContinuousLayout(AudioPlayState playState) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    const int chunkSize = 5;
    final int pageCount = (_ayahList.length / chunkSize).ceil();
    // ValueListenableBuilder reacts to hifz and tajweed toggles without rebuilding the
    // whole screen — the ListView keeps its scroll position exactly.
    return ValueListenableBuilder<bool>(
      valueListenable: _hifzNotifier,
      builder: (context, isHifz, _) => ValueListenableBuilder<Set<int>>(
        valueListenable: _unmaskedNotifier,
        builder: (context, unmasked, _) => ValueListenableBuilder<bool>(
          valueListenable: _tajweedNotifier,
          builder: (context, isTajweed, _) => Directionality(
            textDirection: TextDirection.rtl,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification &&
                    notification.dragDetails != null) {
                  _pauseAutoScrollTemporarily();
                }
                return false;
              },
              child: ListView.builder(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(
                  top: 16,
                  bottom:
                      16.0 +
                      MediaQuery.of(context).padding.bottom +
                      58.0 +
                      16.0,
                ),
                itemCount: pageCount + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      children: [
                        _buildSurahHeaderBanner(theme, isDark),
                        if (_currentSurah.number != 9 &&
                            (_ayahList.isEmpty
                                ? _currentSurah.number != 1
                                : !Ayah.startsWithBasmalah(
                                    _ayahList.first.text,
                                  )))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                            child: _mushafBand(
                              isDark: isDark,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Center(
                                child: Text(
                                  _basmalahText,
                                  textAlign: TextAlign.center,
                                  style: _getArabicTextStyle(
                                    // A heading, not a line of body text: the basmala
                                    // is the one line at the top of the page and it
                                    // was set at the body size.
                                    30 * _fontSizeMultiplier,
                                    height: 1.8,
                                    color: Aya.gold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  }

                  final int pageIndex = index - 1;
                  final int startIdx = pageIndex * chunkSize;
                  final int endIdx = (startIdx + chunkSize).clamp(
                    0,
                    _ayahList.length,
                  );
                  final List<Ayah> chunk = _ayahList.sublist(startIdx, endIdx);

                  final key = _pageKeys.putIfAbsent(
                    pageIndex,
                    () => GlobalKey(),
                  );

                  final List<GestureRecognizer> pageRecs = _pageRecognizers
                      .putIfAbsent(pageIndex, () => []);
                  for (final r in pageRecs) {
                    r.dispose();
                  }
                  pageRecs.clear();

                  final List<MushafPiece> pieces = <MushafPiece>[];
                  // The style every painted character already carries, in the
                  // same order as the pieces' text: the ayah's ink, its tajweed
                  // colour, or the hifz blur. The line builder only ever deals
                  // in characters, so a line can be painted with the styles it
                  // had before it was broken.
                  final List<TextStyle> stylePerChar = <TextStyle>[];
                  int flat = 0;
                  void addPiece(
                    String text,
                    TextStyle style,
                    int ayahIndex, {
                    bool isMark = false,
                  }) {
                    if (text.isEmpty) return;
                    pieces.add(
                      MushafPiece(text, ayahIndex, isMark: isMark, start: flat),
                    );
                    stylePerChar.addAll(
                      List<TextStyle>.filled(text.length, style),
                    );
                    flat += text.length;
                  }
                  // The exact painted text of each ayah, so the header can be resolved
                  // ayah by ayah instead of per chunk of five.
                  final List<String> ayahTexts = <String>[];
                  for (int i = 0; i < chunk.length; i++) {
                    final ayah = chunk[i];
                    final isBookmarked =
                        _bookmarkedAyahNumber == ayah.numberInSurah;
                    final isPlaying =
                        playState.isPlaying &&
                        playState.surahNum == _currentSurah.number &&
                        playState.ayahNum == ayah.numberInSurah;
                    final isSelected = _selectedAyahs.contains(
                      ayah.numberInSurah,
                    );
                    final isHighlighted =
                        isBookmarked || isPlaying || isSelected;
                    final isMaskedInHifz =
                        isHifz && !unmasked.contains(ayah.numberInSurah);

                    final verseStyle = _getArabicTextStyle(
                      22 * _fontSizeMultiplier,
                      height: 2.1,
                      // The ayah ink has its own token: on the dew palette it is ink
                      // on paper, on the night one the cream body colour. It must not
                      // follow the theme's body colour by accident.
                      color: isHighlighted ? Aya.gold : Aya.mushafInk,
                      // The mushaf face has one weight. Asking for bold makes Flutter
                      // synthesise it, which thickens every stroke and is the heaviest
                      // text on the screen.
                      fontWeight: FontWeight.normal,
                    );

                    bool longPressFired = false;
                    Timer? timer;
                    final ayahRec = TapGestureRecognizer()
                      ..onTapDown = (_) {
                        longPressFired = false;
                        timer?.cancel();
                        timer = Timer(const Duration(milliseconds: 400), () {
                          longPressFired = true;
                          _toggleAyahSelection(ayah.numberInSurah);
                        });
                      }
                      ..onTapUp = (_) {
                        timer?.cancel();
                        if (!longPressFired) {
                          if (_selectedAyahs.isNotEmpty) {
                            _toggleAyahSelection(ayah.numberInSurah);
                          } else if (_isHifzMode) {
                            _toggleAyahMasking(ayah.numberInSurah);
                          } else {
                            _showAyahActionSheet(ayah);
                          }
                        }
                      }
                      ..onTapCancel = () {
                        timer?.cancel();
                      };
                    pageRecs.add(ayahRec);

                    final rawSpans = TajweedService.buildSpans(
                      text: "${ayah.text} ",
                      baseStyle: verseStyle,
                      context: context,
                      isEnabled:
                          _isTajweedEnabled &&
                          _quranScriptType == 'hafs' &&
                          !isMaskedInHifz,
                      ayahRecognizer: ayahRec,
                    );

                    if (isMaskedInHifz) {
                      final blurColor =
                          (theme.textTheme.bodyLarge?.color ?? Aya.textPrimary)
                              .withValues(alpha: 0.85);
                      for (final InlineSpan span in rawSpans) {
                        if (span is TextSpan && (span.text?.isNotEmpty ?? false)) {
                          addPiece(
                            span.text!,
                            (span.style ?? verseStyle).copyWith(
                              color: Colors.transparent,
                              shadows: [
                                Shadow(color: blurColor, blurRadius: 16),
                              ],
                            ),
                            i,
                          );
                        }
                      }
                    } else {
                      for (final InlineSpan span in rawSpans) {
                        if (span is TextSpan && (span.text?.isNotEmpty ?? false)) {
                          addPiece(span.text!, span.style ?? verseStyle, i);
                        }
                      }
                    }

                    // The end of an ayah is U+06DD with its number after it, drawn in
                    // the mushaf face alone. That face closes the rosette around the
                    // digits through a calt rule; the ornate parenthesis pair that used
                    // to stand here drew a second ornament over the first, and bold on
                    // a one-weight face was synthesised on top of it.
                    // A no-break space binds the marker to the last word of its
                    // ayah, so it can never be pushed alone onto a line of its own.
                    // Its size comes from the body style, so it sits level with the
                    // text instead of at a fixed 20 pt, and its colour is the gold
                    // that clears 4.5:1 on both the cream and the dark ground.
                    final TextStyle markStyle = verseStyle.copyWith(
                      fontSize: (verseStyle.fontSize ?? 22) * 1.15,
                      color: Aya.goldMid,
                      fontFamilyFallback: const <String>[],
                      fontWeight: FontWeight.normal,
                    );
                    addPiece(
                      "\u00A0\u06DD${toArabicDigits(ayah.numberInSurah)}",
                      markStyle,
                      i,
                      isMark: true,
                    );
                    _markTextStyle = markStyle;
                    ayahTexts.add(
                      '${ayah.text} \u00A0\u06DD${toArabicDigits(ayah.numberInSurah)}',
                    );
                    _chunkTextStyle = verseStyle;
                  }

                  _chunkAyahs[pageIndex] = chunk;
                  _chunkLayouts[pageIndex] = buildChunkLayout(ayahTexts);
                  _chunkAyahTops.remove(pageIndex);

                  final int firstHizb = chunk.isNotEmpty ? chunk.first.hizb : 0;
                  final int firstJuz = chunk.isNotEmpty ? chunk.first.juz : 0;

                  final bool showHizbHeader =
                      pageIndex == 0 ||
                      (pageIndex > 0 &&
                          firstHizb != 0 &&
                          firstHizb !=
                              _ayahList[(pageIndex * chunkSize) - 1].hizb) ||
                      (pageIndex > 0 &&
                          firstHizb == 0 &&
                          firstJuz !=
                              _ayahList[(pageIndex * chunkSize) - 1].juz);

                  return Column(
                    // Stretched, so a block shorter than the page can never sit
                    // centred: every line keeps the reading edge.
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showHizbHeader && (firstHizb > 0 || firstJuz > 0))
                        _buildHizbDivider(firstHizb, firstJuz),
                      VisibilityDetector(
                        key: Key('chunk_$pageIndex'),
                        onVisibilityChanged: (info) {
                          if (info.visibleFraction > 0.5 && chunk.isNotEmpty) {
                            // The header follows what is on screen, not the start of
                            // the surah, so juz and page are never stale mid-surah.
                            if (chunk.first.juz > 0) {
                              _visibleJuzNotifier.value = chunk.first.juz;
                            }
                            if (chunk.first.hizb > 0) {
                              _visibleHizbNotifier.value = chunk.first.hizb;
                            }
                            if (chunk.first.page > 0) {
                              _visiblePageNotifier.value = chunk.first.page;
                            }
                            _debouncedSavePosition(
                              _currentSurah.number,
                              chunk.first.numberInSurah,
                            );
                          }
                        },
                        // Continuous flow: the ayahs run as one block on the page,
                        // with no card surface, border or gap between chunks. The
                        // chunking stays for performance only.
                        child: Padding(
                          key: key,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Directionality(
                            textDirection: TextDirection.rtl,
                            child: LayoutBuilder(
                              builder: (BuildContext context, BoxConstraints c) {
                                final TextStyle bodyStyle =
                                    _chunkTextStyle ?? _fallbackMushafStyle();
                                // The page is measured at the scale it is
                                // painted at. A large system font scale would
                                // otherwise paint every line wider than the
                                // column it was broken to, and the start of
                                // each line would be cut off at the margin.
                                final TextScaler scaler = mushafTextScaler(
                                  MediaQuery.textScalerOf(context),
                                );
                                final MushafChunkLines built = _mushafLinesFor(
                                  pageIndex: pageIndex,
                                  width: c.maxWidth,
                                  pieces: pieces,
                                  body: bodyStyle,
                                  mark: _markTextStyle ?? bodyStyle,
                                  justifyLast: pageIndex < pageCount - 1,
                                  textScaler: scaler,
                                );
                                _chunkAyahTops[pageIndex] = built.ayahTops;
                                final StrutStyle strut = mushafStrut(bodyStyle);
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    for (final MushafLine line in built.lines)
                                      Text.rich(
                                        TextSpan(
                                          children: _paintMushafLine(
                                            line,
                                            stylePerChar,
                                            pageRecs,
                                          ),
                                        ),
                                        textDirection: TextDirection.rtl,
                                        textAlign: TextAlign.right,
                                        textScaler: scaler,
                                        maxLines: 1,
                                        softWrap: false,
                                        overflow: TextOverflow.visible,
                                        strutStyle: strut,
                                      ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      // Where a paper page ends, say which page it was, so a reader
                      // following a printed mushaf can find the same place in it.
                      if (chunk.isNotEmpty &&
                          chunk.last.page > 0 &&
                          endIdx < _ayahList.length &&
                          _ayahList[endIdx].page != chunk.last.page)
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 2),
                          child: Center(
                            child: Text(
                              'صفحة ${toArabicDigits(chunk.last.page)}',
                              style: Aya.sans(
                                10,
                                weight: 400,
                                color: Aya.textTertiary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ), // Directionality
        ), // ValueListenableBuilder<bool> (_tajweedNotifier)
      ), // ValueListenableBuilder<Set<int>>
    ); // ValueListenableBuilder<bool> (_hifzNotifier)
  }

  Widget _buildTopMiniPlayer(
    ThemeData theme,
    bool isDark,
    AudioPlayState playState,
  ) {
    return Container(
      height: 44.0,
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      decoration: BoxDecoration(
        color: theme.appBarTheme.backgroundColor,
        border: Border(
          bottom: BorderSide(
            color: Aya.gold.withValues(alpha: 0.15),
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.skip_previous_rounded, color: Aya.gold, size: 22),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: "الآية السابقة",
            onPressed: () => AudioManager.instance.previousAyah(),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              playState.isPlaying
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              color: Aya.gold,
              size: 26,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: playState.isPlaying ? ("إيقاف مؤقت") : ("تشغيل"),
            onPressed: () => AudioManager.instance.togglePlayPause(),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.skip_next_rounded, color: Aya.gold, size: 22),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: "الآية التالية",
            onPressed: () => AudioManager.instance.nextAyah(),
          ),
          if (playState.ayahNum > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Aya.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                "آية ${playState.ayahNum}",
                style: TextStyle(
                  color: Aya.gold,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          const SizedBox(width: 8),
          Expanded(
            child: ValueListenableBuilder<Duration>(
              valueListenable: AudioManager.instance.durationNotifier,
              builder: (context, duration, child) {
                return ValueListenableBuilder<Duration>(
                  valueListenable: AudioManager.instance.positionNotifier,
                  builder: (context, position, child) {
                    final isSplit =
                        playState.ayahNum > 0 &&
                        !AudioManager.instance.isTimestampSyncMode;
                    final currentAyahIndex = isSplit
                        ? playState.ayahNum - 1
                        : 0;
                    final totalAyahs = _currentSurah.numberOfAyahs;

                    double posVal;
                    double maxVal;

                    if (isSplit) {
                      maxVal = totalAyahs.toDouble();
                      posVal = currentAyahIndex.toDouble();
                      if (duration.inMilliseconds > 0) {
                        posVal +=
                            position.inMilliseconds / duration.inMilliseconds;
                      }
                      if (posVal > maxVal) posVal = maxVal;
                      if (posVal < 0) posVal = 0;
                    } else {
                      maxVal = duration.inMilliseconds.toDouble();
                      maxVal = maxVal > 0 ? maxVal : 1.0;
                      posVal = position.inMilliseconds.toDouble();
                      if (posVal > maxVal) posVal = maxVal;
                      if (posVal < 0) posVal = 0;
                    }

                    return SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2.0,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6.0,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 14.0,
                        ),
                      ),
                      child: Slider(
                        value: posVal,
                        min: 0,
                        max: maxVal,
                        activeColor: Aya.gold,
                        inactiveColor: Aya.gold.withValues(alpha: 0.3),
                        onChanged: (val) {
                          if (!isSplit) {
                            AudioManager.instance.positionNotifier.value =
                                Duration(milliseconds: val.toInt());
                          }
                        },
                        onChangeStart: (val) {
                          if (!isSplit) AudioManager.instance.isSeeking = true;
                        },
                        onChangeEnd: (val) async {
                          if (isSplit) {
                            int targetAyah = val.floor() + 1;
                            if (targetAyah > totalAyahs) {
                              targetAyah = totalAyahs;
                            }
                            if (targetAyah < 1) {
                              targetAyah = 1;
                            }
                            AudioManager.instance.seekToAyahInSplitMode(
                              targetAyah,
                            );
                          } else {
                            await AudioManager.instance.seekTo(
                              Duration(milliseconds: val.toInt()),
                            );
                            Future.delayed(
                              const Duration(milliseconds: 800),
                              () {
                                AudioManager.instance.isSeeking = false;
                              },
                            );
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(Icons.close_rounded, color: Aya.gold, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: "إيقاف الصوت",
            onPressed: () => AudioManager.instance.stop(),
          ),
        ],
      ),
    );
  }

  /// The mushaf body style, for the moment before the first ayah has set it.
  TextStyle _fallbackMushafStyle() => TextStyle(
    fontFamily: Aya.mushafFamily,
    fontFamilyFallback: Aya.mushafFallback,
    fontSize: 22 * Aya.mushafScale,
    height: Aya.mushafLineHeight,
    color: Aya.mushafInk,
    fontWeight: FontWeight.normal,
  );

  /// The lines of one chunk, built once per width and face.
  ///
  /// Measuring a page costs a TextPainter layout per candidate line, so the
  /// result is kept until the column width or the face changes. Colours are not
  /// part of the key: they never move a glyph.
  MushafChunkLines _mushafLinesFor({
    required int pageIndex,
    required double width,
    required List<MushafPiece> pieces,
    required TextStyle body,
    required TextStyle mark,
    required bool justifyLast,
    required TextScaler textScaler,
  }) {
    final String key =
        '${_currentSurah.number}|$pageIndex|${width.toStringAsFixed(1)}|'
        '${body.fontFamily}|${body.fontSize?.toStringAsFixed(2)}|'
        '${body.height?.toStringAsFixed(2)}|${justifyLast ? 1 : 0}|'
        '${textScaler.scale(1).toStringAsFixed(3)}';
    final MushafChunkLines? cached = _mushafLineCache[key];
    if (cached != null) return cached;
    final MushafChunkLines built = buildMushafLines(
      pieces: pieces,
      body: body,
      mark: mark,
      width: width,
      justifyLast: justifyLast,
      textScaler: textScaler,
      strut: mushafStrut(body),
    );
    _mushafLineCache[key] = built;
    return built;
  }

  /// Paints one built line with the styles its characters already had.
  ///
  /// A tatweel the builder added takes the style of the letter it was set
  /// after, so a stretched word keeps its ink, its tajweed colour or its blur
  /// exactly as an unstretched one does.
  List<InlineSpan> _paintMushafLine(
    MushafLine line,
    List<TextStyle> stylePerChar,
    List<GestureRecognizer> recognizers,
  ) {
    final List<InlineSpan> spans = <InlineSpan>[];
    final StringBuffer buffer = StringBuffer();
    TextStyle? current;
    GestureRecognizer? currentRec;

    void flush() {
      if (buffer.isEmpty) return;
      spans.add(
        TextSpan(
          text: buffer.toString(),
          style: current,
          recognizer: currentRec,
        ),
      );
      buffer.clear();
    }

    TextStyle styleAt(int index) {
      if (stylePerChar.isEmpty) return const TextStyle();
      return stylePerChar[index.clamp(0, stylePerChar.length - 1)];
    }

    for (final MushafPiece piece in line.pieces) {
      final GestureRecognizer? rec = piece.ayah < recognizers.length
          ? recognizers[piece.ayah]
          : null;
      int at = piece.start;
      for (int i = 0; i < piece.text.length; i++) {
        final String ch = piece.text[i];
        final TextStyle style;
        if (piece.strokes.contains(i)) {
          style = styleAt(at > piece.start ? at - 1 : piece.start);
        } else {
          style = styleAt(at);
          at++;
        }
        if (!identical(current, style) || !identical(currentRec, rec)) {
          flush();
          current = style;
          currentRec = rec;
        }
        buffer.write(ch);
      }
    }
    flush();
    return spans;
  }
}

/// Draws the mushaf cartouche behind the basmala and the surah header.
class _MushafBandPainter extends CustomPainter {
  _MushafBandPainter({required this.fill, required this.border});

  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
      const Radius.circular(12),
    );
    canvas.drawRRect(rect, Paint()..color = fill);
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(covariant _MushafBandPainter old) =>
      old.fill != fill || old.border != border;
}
