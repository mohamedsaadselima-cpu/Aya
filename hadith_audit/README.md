# Hadith grading audit

The grading audit built for the hadith section that Al-Nada carried until
9 December 2026. Mo asked for the section to leave the app that day; this
directory keeps the audit in case the section is restored or the data is reused
elsewhere. Nothing here is bundled into the app or read at runtime.

## What is here

- `grades.json` - per-record rulings for the 13 books that were bundled,
  schema `aya-hadith-grades/2`, generated 2026-12-08. Each entry is a list of
  `[grade, source]` pairs transcribed from a named printed edition. 41,836 of
  71,780 records carry at least one ruling.
- `coverage.csv`, `coverage.md` - per book: records, graded before this pass,
  graded after, still ungraded, the printed edition used, and why anything was
  left ungraded.
- `provenance.md` - the printed edition and digital copy behind each book, and
  how each record was matched to it.

## How the rulings were made

Every grade is the printed edition's own wording, transcribed: al-Arna'ut's
footnotes in the Risala edition of Musnad Ahmad, al-Albani and the Dar al-Salam
editors for the four Sunan, Salim al-Hilali for Malik, al-Albani for Adab
al-Mufrad and Bulugh al-Maram. Nothing is inferred from a chain.

The corpus numbering is dense and matches no print, so a grade was attached by
matching the record's own text against the edition, never by number. A record
whose text could not be matched unambiguously was left ungraded rather than
guessed.

## What is not covered

- Bukhari and Muslim: 14,645 records, 0 graded. Their printed editions do not
  rule on each hadith; the soundness of the book is not a per-record grade.
- Mishkat, Riyad al-Salihin and Shama'il: 6,726 records. No obtainable source
  with per-record rulings.

## Where the section went

The removal is commit `7730141` on branch `remove-hadith-section`. The section
itself, its screens and its bundled databases remain in this repository's
history at `7caec21` and earlier, so restoring it is a revert away.
