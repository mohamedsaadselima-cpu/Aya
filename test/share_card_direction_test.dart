import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/widgets/share_card_canvas.dart';

/// A share card is Arabic by default, and a Latin line inside it still has to
/// run left to right. Direction is decided by the first strong character:
/// Arabic-Indic digits live in the Arabic block but are not strong, so an ayah
/// number must never flip a Latin line.
void main() {
  test('a Latin-leading line carrying an Arabic-Indic number stays LTR', () {
    expect(
      ShareCardCanvas.lineDirection('Al-Baqara ٢٥٥', TextDirection.rtl),
      TextDirection.ltr,
    );
  });

  test('an Arabic-leading line stays RTL', () {
    expect(
      ShareCardCanvas.lineDirection('سورة البقرة 255', TextDirection.rtl),
      TextDirection.rtl,
    );
  });

  test('a line with no strong character keeps the fallback it had', () {
    expect(
      ShareCardCanvas.lineDirection('٢٥٥ / 255', TextDirection.rtl),
      TextDirection.ltr,
    );
  });
}
