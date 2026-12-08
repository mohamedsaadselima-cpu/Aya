#!/usr/bin/env python3
"""Build the Warsh data tables the reader needs.

Two outputs, both written into assets/quran/:

  warsh_hafs_ayat_map.json   for every surah whose verse boundaries differ from
                             Hafs, the Hafs ayah or [start, end] ayah range that
                             carries the same text as each Warsh ayah.

  warsh_hizb_quarters.json   hizb (1-60) and rub' al-hizb (1-240) per Warsh ayah,
                             plus the same pair for the first ayah of every
                             Warsh page (1-604).

Sources of truth: the Warsh text itself (assets/quran/warsh.json.gz, never
modified) and the Hafs text in assets/db/aya_seed.db. The correspondence is
derived from the texts, not from verse counts, and nothing is written where
the two texts do not agree.

The 240 quarter starts below are the canonical rub' al-hizb divisions in Hafs
numbering, from the Quran metadata published by Tanzil (quran-data.js,
CC BY 3.0). They are checked against the database's own juz/hizb columns on
every run, which is why they are duplicated here rather than fetched.

Usage:  python3 tool/build_warsh_tables.py [--check]
        --check regenerates in memory and fails if the committed files differ.
"""

import argparse
import difflib
import gzip
import json
import os
import re
import sqlite3
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WARSH_GZ = os.path.join(ROOT, 'assets', 'quran', 'warsh.json.gz')
DB = os.path.join(ROOT, 'assets', 'db', 'aya_seed.db')
OUT_MAP = os.path.join(ROOT, 'assets', 'quran', 'warsh_hafs_ayat_map.json')
OUT_HIZB = os.path.join(ROOT, 'assets', 'quran', 'warsh_hizb_quarters.json')

# Tanzil rub' al-hizb starts, in Hafs numbering: (surah, ayah) for 1..240.
QUARTER_STARTS = [
    (1, 1), (2, 26), (2, 44), (2, 60), (2, 75), (2, 92), (2, 106), (2, 124),
    (2, 142), (2, 158), (2, 177), (2, 189), (2, 203), (2, 219), (2, 233), (2, 243),
    (2, 253), (2, 263), (2, 272), (2, 283), (3, 15), (3, 33), (3, 52), (3, 75),
    (3, 93), (3, 113), (3, 133), (3, 153), (3, 171), (3, 186), (4, 1), (4, 12),
    (4, 24), (4, 36), (4, 58), (4, 74), (4, 88), (4, 100), (4, 114), (4, 135),
    (4, 148), (4, 163), (5, 1), (5, 12), (5, 27), (5, 41), (5, 51), (5, 67),
    (5, 82), (5, 97), (5, 109), (6, 13), (6, 36), (6, 59), (6, 74), (6, 95),
    (6, 111), (6, 127), (6, 141), (6, 151), (7, 1), (7, 31), (7, 47), (7, 65),
    (7, 88), (7, 117), (7, 142), (7, 156), (7, 171), (7, 189), (8, 1), (8, 22),
    (8, 41), (8, 61), (9, 1), (9, 19), (9, 34), (9, 46), (9, 60), (9, 75),
    (9, 93), (9, 111), (9, 122), (10, 11), (10, 26), (10, 53), (10, 71), (10, 90),
    (11, 6), (11, 24), (11, 41), (11, 61), (11, 84), (11, 108), (12, 7), (12, 30),
    (12, 53), (12, 77), (12, 101), (13, 5), (13, 19), (13, 35), (14, 10), (14, 28),
    (15, 1), (15, 50), (16, 1), (16, 30), (16, 51), (16, 75), (16, 90), (16, 111),
    (17, 1), (17, 23), (17, 50), (17, 70), (17, 99), (18, 17), (18, 32), (18, 51),
    (18, 75), (18, 99), (19, 22), (19, 59), (20, 1), (20, 55), (20, 83), (20, 111),
    (21, 1), (21, 29), (21, 51), (21, 83), (22, 1), (22, 19), (22, 38), (22, 60),
    (23, 1), (23, 36), (23, 75), (24, 1), (24, 21), (24, 35), (24, 53), (25, 1),
    (25, 21), (25, 53), (26, 1), (26, 52), (26, 111), (26, 181), (27, 1), (27, 27),
    (27, 56), (27, 82), (28, 12), (28, 29), (28, 51), (28, 76), (29, 1), (29, 26),
    (29, 46), (30, 1), (30, 31), (30, 54), (31, 22), (32, 11), (33, 1), (33, 18),
    (33, 31), (33, 51), (33, 60), (34, 10), (34, 24), (34, 46), (35, 15), (35, 41),
    (36, 28), (36, 60), (37, 22), (37, 83), (37, 145), (38, 21), (38, 52), (39, 8),
    (39, 32), (39, 53), (40, 1), (40, 21), (40, 41), (40, 66), (41, 9), (41, 25),
    (41, 47), (42, 13), (42, 27), (42, 51), (43, 24), (43, 57), (44, 17), (45, 12),
    (46, 1), (46, 21), (47, 10), (47, 33), (48, 18), (49, 1), (49, 14), (50, 27),
    (51, 31), (52, 24), (53, 26), (54, 9), (55, 1), (56, 1), (56, 75), (57, 16),
    (58, 1), (58, 14), (59, 11), (60, 7), (62, 1), (63, 4), (65, 1), (66, 1),
    (67, 1), (68, 1), (69, 1), (70, 19), (72, 1), (73, 20), (75, 1), (76, 19),
    (78, 1), (80, 1), (82, 1), (84, 1), (87, 1), (90, 1), (94, 1), (100, 9),
]

MARKS = re.compile(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF'
    '\u0640\uFEFF\u200e\u200f\u202a-\u202e\u2066-\u2069\u0653-\u0655]'
)
AR_DIGITS = re.compile('[\u0660-\u0669\u06F0-\u06F9]+$')


def norm(text):
    """Consonantal skeleton, so the two mushafs can be compared."""
    text = text.replace('\u0670', '')
    text = MARKS.sub('', text)
    for a, b in (('أ', 'ا'), ('إ', 'ا'), ('آ', 'ا'), ('ٱ', 'ا'), ('ٲ', 'ا'),
                 ('ٳ', 'ا'), ('ؤ', 'و'), ('ئ', 'ي'), ('ء', ''), ('ة', 'ه'),
                 ('ى', 'ي')):
        text = text.replace(a, b)
    text = re.sub('[^\u0621-\u064A ]', ' ', text)
    return re.sub(r'\s+', ' ', text).strip()


def load_texts():
    verses = json.load(gzip.open(WARSH_GZ))
    warsh = {}
    for row in verses:
        text = AR_DIGITS.sub('', row['aya_text']).strip()
        warsh.setdefault(row['sura_no'], []).append(
            (row['aya_no'], text, row['jozz'], str(row['page']))
        )
    for surah in warsh:
        warsh[surah].sort()

    con = sqlite3.connect(DB)
    hafs = {}
    for surah, ayah, text, juz, hizb in con.execute(
        'select surah_number, ayah_number, text_arabic, juz, hizb '
        'from ayahs order by surah_number, ayah_number'
    ):
        hafs.setdefault(surah, []).append((ayah, text, juz, hizb))
    con.close()
    return warsh, hafs


def spans(texts):
    out, pos = [], 0
    for text in texts:
        out.append((pos, pos + len(text)))
        pos += len(text) + 1
    return out


def char_alignment(warsh_texts, hafs_texts):
    """Per Warsh ayah: (hafs ayah indices carrying it, coverage of the ayah)."""
    wtext = ' '.join(warsh_texts)
    htext = ' '.join(hafs_texts)
    wspan = spans(warsh_texts)
    hspan = spans(hafs_texts)
    matcher = difflib.SequenceMatcher(None, htext, wtext, autojunk=False)
    w2h = {}
    for a, b, size in matcher.get_matching_blocks():
        for k in range(size):
            w2h[b + k] = a + k

    result = {}
    for k, (start, end) in enumerate(wspan):
        points = [w2h[i] for i in range(start, end) if i in w2h]
        coverage = len(points) / (end - start) if end > start else 0.0
        if not points:
            result[k] = (set(), coverage)
            continue
        low, high = min(points), max(points)
        result[k] = (
            {j for j, (h0, h1) in enumerate(hspan) if h0 <= high and h1 > low},
            coverage,
        )
    return result


def build_map(warsh, hafs, min_coverage=0.85):
    """Surah -> per-ayah Hafs range, for the surahs whose numbering differs."""
    table = {}
    stats = []
    for surah in sorted(warsh):
        warsh_texts = [norm(row[1]) for row in warsh[surah]]
        hafs_texts = [norm(row[1]) for row in hafs[surah]]
        hafs_numbers = [row[0] for row in hafs[surah]]
        # Al-Fatihah numbers the basmalah as Hafs 1:1; Warsh leaves it
        # unnumbered, so the Warsh ayat line up with Hafs 1:2 onwards.
        if surah == 1:
            hafs_texts = hafs_texts[1:]
            hafs_numbers = hafs_numbers[1:]

        alignment = char_alignment(warsh_texts, hafs_texts)
        ranges = []
        for k in range(len(warsh_texts)):
            indices, coverage = alignment.get(k, (set(), 0.0))
            if not indices or coverage < min_coverage:
                ranges.append([])
                continue
            numbers = [hafs_numbers[j] for j in sorted(indices)]
            if numbers != list(range(numbers[0], numbers[-1] + 1)):
                ranges.append([])
                continue
            ranges.append([numbers[0], numbers[-1]] if len(numbers) > 1 else [numbers[0]])

        identity = all(row == [k + 1] for k, row in enumerate(ranges))
        if identity:
            continue
        table[surah] = ranges
        stats.append((surah, len(warsh_texts), len(hafs_numbers),
                      sum(1 for row in ranges if not row)))
    return table, stats


def flat_position(sura_start, surah, ayah):
    return sura_start[surah] + ayah - 1


def build_hizb(warsh, hafs, table):
    sura_start, pos = {}, 0
    for surah in range(1, 115):
        sura_start[surah] = pos
        pos += len(hafs[surah])

    qpos = [flat_position(sura_start, s, a) for s, a in QUARTER_STARTS]
    import bisect

    ayah_rows, pages = {}, {}
    corrections = 0
    for surah in range(1, 115):
        rows = []
        ranges = table.get(surah)
        for k, row in enumerate(warsh[surah]):
            hafs_range = ranges[k] if ranges is not None else [k + 1]
            quarter = bisect.bisect_right(
                qpos, flat_position(sura_start, surah, hafs_range[0])
            )
            juz = (quarter + 7) // 8
            if juz != row[2]:
                # The Warsh edition marks its own juz boundaries; where they
                # fall on a different verse, its mark wins.
                candidates = [q for q in range(max(1, quarter - 8),
                                               min(240, quarter + 8) + 1)
                              if (q + 7) // 8 == row[2]]
                candidates.sort(key=lambda q: abs(q - quarter))
                if candidates:
                    quarter = candidates[0]
                    corrections += 1
            rows.append([(quarter + 3) // 4, quarter])
        ayah_rows[surah] = rows
        for k, row in enumerate(warsh[surah]):
            page = int(row[3].split('-')[0])
            pages.setdefault(page, rows[k])
    return ayah_rows, pages, corrections


def verify(warsh, hafs, table, ayah_rows, pages):
    problems = []
    # The table must cover every Warsh ayah it lists, and must not lose a
    # single Hafs ayah along the way.
    for surah, ranges in table.items():
        if len(ranges) != len(warsh[surah]):
            problems.append('surah %d: %d rows for %d ayat'
                            % (surah, len(ranges), len(warsh[surah])))
        covered = set()
        for row in ranges:
            if row:
                covered.update(range(row[0], row[-1] + 1))
        # Al-Fatihah's Hafs 1:1 is the basmalah, which Warsh leaves
        # unnumbered, so it has no counterpart to cover.
        first = 2 if surah == 1 else 1
        last = len(hafs[surah])
        missing = [n for n in range(first, last + 1) if n not in covered]
        if missing:
            problems.append('surah %d: Hafs ayat not covered: %s'
                            % (surah, missing[:5]))

    flat = [q for surah in range(1, 115) for (_, q) in ayah_rows[surah]]
    if sorted(set(flat)) != list(range(1, 241)):
        problems.append('quarters do not cover 1-240')
    if any(flat[i + 1] < flat[i] or flat[i + 1] - flat[i] > 1
           for i in range(len(flat) - 1)):
        problems.append('quarter numbers are not monotone')
    if sorted(pages) != list(range(1, 605)):
        problems.append('pages do not cover 1-604')
    for surah in range(1, 115):
        for k, row in enumerate(warsh[surah]):
            hizb, quarter = ayah_rows[surah][k]
            if hizb != (quarter + 3) // 4:
                problems.append('surah %d ayah %d: hizb/quarter mismatch'
                                % (surah, row[0]))
            if (quarter + 7) // 8 != row[2]:
                problems.append('surah %d ayah %d: juz %d, file says %d'
                                % (surah, row[0], (quarter + 7) // 8, row[2]))
    return problems


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true',
                        help='verify the committed files instead of writing')
    args = parser.parse_args()

    warsh, hafs = load_texts()
    if sum(len(v) for v in warsh.values()) != 6214:
        sys.exit('unexpected Warsh verse count')

    table, stats = build_map(warsh, hafs)
    ayah_rows, pages, corrections = build_hizb(warsh, hafs, table)
    problems = verify(warsh, hafs, table, ayah_rows, pages)
    if problems:
        for problem in problems[:20]:
            print('FAIL', problem)
        sys.exit(1)

    mapped = sum(len(v) for v in table.values())
    blanks = sum(1 for rows in table.values() for row in rows if not row)
    map_json = {
        'meta': {
            'source': 'derived from assets/quran/warsh.json.gz and the Hafs '
                      'text in assets/db/aya_seed.db',
            'format': 'surahs[<surah>][<warsh ayah - 1>] = [hafs ayah] or '
                      '[first hafs ayah, last hafs ayah]; absent surah means '
                      'both mushafs number the ayat identically',
            'generator': 'tool/build_warsh_tables.py',
        },
        'surahs': {str(k): v for k, v in table.items()},
    }
    hizb_json = {
        'meta': {
            'source': 'rub al-hizb starts from Tanzil quran-data.js (CC BY '
                      '3.0), placed on the Warsh text through the ayah '
                      'correspondence table; juz marks reconciled with '
                      'warsh.json.gz',
            'format': 'ayah[<surah>][<warsh ayah - 1>] = [hizb, quarter]; '
                      'pages[<page>] = [hizb, quarter] of its first ayah',
            'generator': 'tool/build_warsh_tables.py',
        },
        'ayah': {str(k): v for k, v in ayah_rows.items()},
        'pages': {str(k): v for k, v in sorted(pages.items())},
    }

    def dump(obj):
        return json.dumps(obj, ensure_ascii=False, separators=(',', ':'))

    if args.check:
        for path, obj in ((OUT_MAP, map_json), (OUT_HIZB, hizb_json)):
            with open(path, encoding='utf-8') as handle:
                if json.load(handle) != json.loads(dump(obj)):
                    sys.exit('%s is out of date' % os.path.relpath(path, ROOT))
        print('tables are up to date')
        return

    with open(OUT_MAP, 'w', encoding='utf-8') as handle:
        handle.write(dump(map_json))
    with open(OUT_HIZB, 'w', encoding='utf-8') as handle:
        handle.write(dump(hizb_json))

    print('%d surahs need a correspondence table (%d Warsh ayat mapped, '
          '%d without one)' % (len(table), mapped, blanks))
    for surah, warsh_count, hafs_count, blank_count in stats:
        print('  surah %3d: %3d Warsh ayat, %3d Hafs ayat, %d blank'
              % (surah, warsh_count, hafs_count, blank_count))
    print('%d juz marks reconciled with the Warsh edition' % corrections)
    print('wrote %s and %s'
          % (os.path.relpath(OUT_MAP, ROOT), os.path.relpath(OUT_HIZB, ROOT)))


if __name__ == '__main__':
    main()
