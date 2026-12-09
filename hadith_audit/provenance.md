# Provenance — where every grade comes from

Nothing in `grades.json` was derived from analysing a chain. Each entry is a
ruling a named printed edition carries for that record, transcribed from a
digital copy of that edition, and matched to the app's record by its text.

| Book | Printed edition used | Digital copy | Matched to app by |
|---|---|---|---|
| `abudawud` | سنن أبي داود — ت محمد محيي الدين عبد الحميد (الدار السلام)؛ وأحكام الألباني (صحيح سنن أبي داود) | `fawazahmed0/hadith-api` (sunnah.com grade metadata) | hadith text |
| `tirmidhi` | جامع الترمذي — ت أحمد محمد شاكر / بشار عواد معروف؛ وأحكام الألباني | same | hadith text |
| `nasai` | سنن النسائي — ت أبو غدة؛ وأحكام الألباني | same | hadith text |
| `ibnmajah` | سنن ابن ماجه — ت محمد فؤاد عبد الباقي؛ وأحكام الألباني والأرنؤوط | same | hadith text |
| `malik` | موطأ مالك — ت سليم الهلالي | same | hadith text |
| `ahmad` | مسند أحمد — ط الرسالة، تحقيق شعيب الأرنؤوط وآخرين، مؤسسة الرسالة ١٤٢١هـ | `files.turath.io/books-v3/25794.json` (Shamela 25794) | hadith text |
| `adabalmufrad` | الأدب المفرد — بأحكام الألباني، ت سمير الزهري | Shamela 9647 | hadith text |
| `bulughalmaram` | حكم الطبعة المثبت في متن التطبيق نفسه (تخريج الألباني) | the app's own `ara-bulughalmaram.json` | inline in the record text |
| `bukhari`, `muslim`, `mishkat`, `riyadussalihin`, `shamail` | no source obtained | — | — |

## Why the app's numbering could not be used directly

The app's corpus is renumbered: its hadith numbers are dense (1..N) and do not
correspond to the printed editions' numbers (checked: 0% agreement with the
Risala numbering for Musnad Ahmad, 6% for al-Adab al-Mufrad). Every grade was
therefore attached by matching the record's own text against the printed text,
never by number.

## How a match was accepted

1. The record's text (diacritics, tatweel and «صلى الله عليه وسلم» removed) is
   looked up in the printed text by 40-character n-grams; a match is accepted
   only when the n-gram is unique in the printed book, or when several n-grams
   agree within a short window.
2. For Musnad Ahmad, the grade is taken from the footnote marker that closes
   the hadith in the print (al-Arna'ut's footnote for that hadith). If the
   nearest footnote marker is more than ~450 characters after the matched text,
   or the footnote's first sentence is not a ruling, the record is left
   ungraded rather than guessed.
3. Anything ambiguous (the text occurs in several places with different
   rulings, or no clean match) is left ungraded.

## Numbers

- 71,780 records in the corpus.
- Before: 18,056 carried a grade string, 1,037 were placeholders (no badge),
  38,042 displayed «غير مخرّج», 14,645 (Bukhari + Muslim) displayed «صحيح»
  only because of a code default.
- After: 41,836 graded from a named printed edition; 29,944 ungraded and shown
  as «لا حكم في الطبعة».

## Caveats worth knowing

- The four Sunan grades are transcribed from sunnah.com's published grade
  metadata for those prints, not re-read from page images. The existing
  «(Darussalam)» strings in the repo's `grades.json` were kept where they were
  real grade words; seven junk strings per book (e.g. `1819 (Darussalam)`,
  `Sah, Sahih (Darussalam)`) were dropped.
- Musnad Ahmad's grades are al-Arna'ut's, verbatim. Where his footnote grades
  the chain rather than the hadith the string says so («إسناده صحيح» vs
  «حديث صحيح») — that distinction was preserved, not flattened.
- Bukhari and Muslim carry no per-record grading in their printed editions.
  Their authenticity is a property of the book, not a ruling on each hadith,
  so no record in those two books is graded here.
