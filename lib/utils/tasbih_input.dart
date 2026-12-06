/// Accept decimal digits only, including Arabic-Indic and Persian digits.
/// Signs, fractions, empty values and out-of-range integers are invalid.
const int maxTasbihTarget = 1000000;

int? parseTasbihTarget(String input) {
  final normalized = String.fromCharCodes(
    input.trim().runes.map((rune) {
      if (rune >= 0x0660 && rune <= 0x0669) return rune - 0x0660 + 0x30;
      if (rune >= 0x06f0 && rune <= 0x06f9) return rune - 0x06f0 + 0x30;
      return rune;
    }),
  );
  if (!RegExp(r'^[0-9]+$').hasMatch(normalized)) return null;
  final value = int.tryParse(normalized);
  return value != null && value > 0 && value <= maxTasbihTarget ? value : null;
}
