#!/usr/bin/env python3
"""Build the prebuilt hadith databases that ship inside the APK.

The app used to parse a book's JSON on the device the first time the book was
opened: 25 MB of text decoded into a list of 26,363 records on a heap capped at
128 to 256 MB, which is an OOM kill on a low-memory phone, and the copy it left
in SQLite was 2.8x the JSON. Instead the databases are built here, at build
time, and the app copies one into place on first open the way it already does
for assets/db/aya_seed.db.

The schema is the one the app queries, minus the duplicated search columns: the
old table kept a second full copy of every hadith in search_arabic/search_english
and indexed that copy. FTS5 now indexes the text itself as external content,
which measured 46% smaller over the twelve books.

    python3 tools/generate_hadith_databases.py
    python3 tools/generate_hadith_databases.py --check

Output: assets/hadith_db/<book>.db plus manifest.json, which records the row
count and the sha256 of the source JSON for every book.

--check builds everything a second time into a scratch directory and compares
it byte for byte with what is already there. The release workflow runs both, so
a build fails, rather than warns, when a database is not reproducible from the
assets in the tree or when a book's JSON changed without its database being
rebuilt.
"""

import hashlib
import json
import os
import shutil
import sqlite3
import sys

SRC = "assets/hadith"
OUT = "assets/hadith_db"

SCHEMA = """
CREATE TABLE hadith_books (
  book_id TEXT PRIMARY KEY,
  lang TEXT NOT NULL,
  downloaded_at INTEGER NOT NULL
);
CREATE TABLE hadiths (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  book_id TEXT NOT NULL,
  hadith_number INTEGER,
  arabic TEXT NOT NULL,
  english TEXT NOT NULL,
  grades TEXT NOT NULL
);
CREATE INDEX idx_hadiths_book ON hadiths(book_id);
CREATE VIRTUAL TABLE hadiths_fts USING fts5(
  arabic, english,
  content='hadiths', content_rowid='id',
  tokenize='unicode61 remove_diacritics 2'
);
"""


def book_id(name: str) -> str:
    """ara-bukhari.json -> ara_bukhari, the shape the app keys books by."""
    return os.path.splitext(name)[0].replace("-", "_")


def build(path: str, out_path: str) -> dict:
    with open(path, "rb") as handle:
        raw_bytes = handle.read()
    source_sha = hashlib.sha256(raw_bytes).hexdigest()
    data = json.loads(raw_bytes)
    hadiths = data.get("hadiths") or data.get("hadith") or []
    if not hadiths:
        raise SystemExit(f"{path} carries no hadiths")

    name = os.path.basename(path)
    lang = name.split("-")[0]
    key = book_id(name)

    if os.path.exists(out_path):
        os.remove(out_path)
    db = sqlite3.connect(out_path)
    db.executescript(SCHEMA)
    db.execute("INSERT INTO hadith_books VALUES (?,?,?)", (key, lang, 0))

    rows = []
    for hadith in hadiths:
        text = (
            hadith.get("text")
            or hadith.get("hadithText")
            or hadith.get("arabic")
            or hadith.get("body")
            or ""
        )
        number = (
            hadith.get("hadithnumber")
            or hadith.get("hadithNumber")
            or hadith.get("number")
            or 0
        )
        rows.append(
            (
                key,
                number,
                text if lang == "ara" else "",
                text if lang == "eng" else "",
                json.dumps(hadith.get("grades") or [], ensure_ascii=False),
            )
        )
    db.executemany(
        "INSERT INTO hadiths (book_id, hadith_number, arabic, english, grades) "
        "VALUES (?,?,?,?,?)",
        rows,
    )
    db.execute(
        "INSERT INTO hadiths_fts(rowid, arabic, english) "
        "SELECT id, arabic, english FROM hadiths WHERE book_id = ?",
        (key,),
    )
    db.commit()
    db.execute("VACUUM")
    stored = db.execute(
        "SELECT COUNT(*) FROM hadiths WHERE book_id = ?", (key,)
    ).fetchone()[0]
    db.close()
    if stored != len(hadiths):
        raise SystemExit(f"{name}: wrote {stored} rows for {len(hadiths)} hadiths")
    return {
        "book_id": key,
        "source": name,
        "source_sha256": source_sha,
        "source_bytes": len(raw_bytes),
        "hadiths": stored,
        "database_bytes": os.path.getsize(out_path),
    }


def _sha256(path: str) -> str:
    with open(path, "rb") as handle:
        return hashlib.sha256(handle.read()).hexdigest()


def check() -> int:
    """Rebuild into a scratch directory and compare with what is on disk."""
    global OUT
    real = OUT
    scratch = OUT + ".check"
    if os.path.isdir(scratch):
        shutil.rmtree(scratch)
    OUT = scratch
    try:
        if main() != 0:
            print("check: the generator failed on a second run")
            return 1
    finally:
        OUT = real
    problems = []
    names = sorted(set(os.listdir(real)) | set(os.listdir(scratch)))
    for name in names:
        one, two = os.path.join(real, name), os.path.join(scratch, name)
        if not (os.path.isfile(one) and os.path.isfile(two)):
            problems.append(f"{name}: present in only one of the two runs")
            continue
        if _sha256(one) != _sha256(two):
            problems.append(f"{name}: rebuilt file differs from the one on disk")
    shutil.rmtree(scratch)
    if problems:
        for problem in problems:
            print("check: " + problem)
        print(f"check: {len(problems)} problem(s); the databases are not reproducible")
        return 1
    print(f"check: {len(names)} files rebuilt identically")
    return 0


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    books = []
    for name in sorted(os.listdir(SRC)):
        if not name.endswith(".json") or name == "grades.json":
            continue
        books.append(build(os.path.join(SRC, name), os.path.join(OUT, book_id(name) + ".db")))
    manifest = {
        "note": (
            "generated by tools/generate_hadith_databases.py; do not edit by hand"
        ),
        "books": books,
        "total_hadiths": sum(b["hadiths"] for b in books),
        "total_database_bytes": sum(b["database_bytes"] for b in books),
        "total_source_bytes": sum(b["source_bytes"] for b in books),
    }
    with open(os.path.join(OUT, "manifest.json"), "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, indent=1, sort_keys=True)
        handle.write("\n")
    for book in books:
        print(
            f"{book['book_id']:20} {book['hadiths']:6d} hadiths "
            f"{book['database_bytes']/1e6:6.1f} MB "
            f"from {book['source_bytes']/1e6:6.1f} MB json"
        )
    print(
        f"{'TOTAL':20} {manifest['total_hadiths']:6d} hadiths "
        f"{manifest['total_database_bytes']/1e6:6.1f} MB "
        f"from {manifest['total_source_bytes']/1e6:6.1f} MB json"
    )
    return 0


if __name__ == "__main__":
    if "--check" in sys.argv[1:]:
        sys.exit(check())
    sys.exit(main())
