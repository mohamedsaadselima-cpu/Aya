#!/usr/bin/env python3
"""Generate test/fixtures/quran_letters_reference.json.

The mushaf that ships in assets/db/aya_seed.db was checked against an outside
source once, by hand. This script makes that check repeatable: it fetches the
King Fahd (QPC) hafs text from quran.com, reduces both sides to letters only,
and records a hash per ayah. The test that reads the fixture runs offline, so a
re-run of this script is only needed when someone wants to re-verify against the
live reference.

    python3 tools/generate_quran_letters_reference.py

Comparison rule, applied to both sides before hashing:
  * drop combining marks (Unicode category Mn),
  * drop Arabic-Indic digits (the reference ends every ayah with its number),
  * drop whitespace, including the non-breaking space the reference uses,
  * drop the kashida U+0640, which the reference inserts for justification in
    33 ayat (the word كلا, stretched as كـلا). That is a typographic stretch,
    not a letter, so it is ignored rather than treated as a difference.

Everything that survives that rule and still differs is listed in
KNOWN_DIFFERENCES below, with the stored and reference letters spelled out, so
the exception is visible in the fixture rather than silently normalised away.
"""

import json
import re
import sqlite3
import sys
import time
import unicodedata
import urllib.request
from datetime import date
from hashlib import sha256

API = "https://api.quran.com/api/v4/quran/verses/qpc_hafs?chapter_number={}"
SEED = "assets/db/aya_seed.db"
OUT = "test/fixtures/quran_letters_reference.json"
UA = {
    "User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/120 Safari/537.36",
    "Accept": "application/json",
}

# Ayat where the seed and the reference differ by encoding rather than by
# letter. Each entry names the ayah and both spellings; the test fails if one
# of these stops being true, so the list cannot quietly go stale.
KNOWN_DIFFERENCES = {
    "35:43": (
        "The seed writes the hamza on the yeh as ي followed by U+0655, the way "
        "it does everywhere else in the corpus; quran.com writes the precomposed "
        "ئ in this one place. Same letter, two encodings."
    ),
}

SPACE = re.compile(r"[\s\u00A0\u200B\u200E\u200F\u061C]+")
DIGITS = re.compile(r"[\u0660-\u0669\u06F0-\u06F9]+")


def letters(text: str) -> str:
    text = DIGITS.sub("", text)
    text = "".join(c for c in text if unicodedata.category(c) != "Mn")
    text = text.replace("\u0640", "")
    return SPACE.sub("", text)


def digest(text: str) -> str:
    return sha256(text.encode()).hexdigest()[:16]


def fetch(reference_path: str) -> dict:
    verses = {}
    for surah in range(1, 115):
        url = API.format(surah)
        for attempt in range(3):
            try:
                request = urllib.request.Request(url, headers=UA)
                with urllib.request.urlopen(request, timeout=30) as response:
                    payload = json.load(response)
                break
            except Exception:
                if attempt == 2:
                    raise
                time.sleep(1.5)
        for verse in payload["verses"]:
            verses[verse["verse_key"]] = verse["text_qpc_hafs"]
    return verses


def main() -> int:
    reference = fetch(OUT)
    if len(reference) != 6236:
        print(f"reference came back with {len(reference)} ayat, expected 6236")
        return 1

    stored = {
        f"{surah}:{ayah}": text
        for surah, ayah, text in sqlite3.connect(SEED).execute(
            "SELECT surah_number, ayah_number, text_arabic FROM ayahs"
        )
    }

    ayat = {}
    unexpected = []
    seen = {}
    for key, text in sorted(stored.items(), key=lambda kv: tuple(map(int, kv[0].split(":")))):
        stored_letters = letters(text)
        reference_letters = letters(reference[key])
        if stored_letters == reference_letters:
            ayat[key] = digest(reference_letters)
            continue
        if key not in KNOWN_DIFFERENCES:
            unexpected.append((key, stored_letters, reference_letters))
            continue
        seen[key] = {"stored": stored_letters, "reference": reference_letters}
        ayat[key] = digest(reference_letters)

    if unexpected:
        for key, a, b in unexpected[:10]:
            print(f"{key}\n  stored: {a}\n  ref   : {b}")
        print(f"{len(unexpected)} ayat differ and are not recorded as known")
        return 1
    if set(seen) != set(KNOWN_DIFFERENCES):
        print(f"recorded differences that no longer differ: {set(KNOWN_DIFFERENCES) - set(seen)}")
        return 1

    fixture = {
        "meta": {
            "source": "https://api.quran.com/api/v4/quran/verses/qpc_hafs",
            "fetched": date.today().isoformat(),
            "ayat": len(ayat),
            "compared": "assets/db/aya_seed.db, ayahs.text_arabic",
            "rule": (
                "letters only on both sides: combining marks (Mn), Arabic-Indic "
                "digits, whitespace and the kashida U+0640 removed"
            ),
            "kashida_note": (
                "the reference stretches the word كلا with U+0640 in 33 ayat; "
                "that is a justification stretch, not a letter, so it is ignored"
            ),
            "known_differences_note": (
                "ayat where the two sides differ by encoding rather than letter; "
                "spelled out below and asserted by the test"
            ),
        },
        "known_differences": {
            key: {"why": KNOWN_DIFFERENCES[key], **seen[key]} for key in sorted(seen)
        },
        "ayat": ayat,
    }
    with open(OUT, "w", encoding="utf-8") as handle:
        json.dump(fixture, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write("\n")
    print(f"wrote {OUT}: {len(ayat)} ayat, {len(seen)} known difference(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
