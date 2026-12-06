import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/utils/tasbih_input.dart';

void main() {
  test('normalizes Arabic-Indic and Persian decimal digits', () {
    expect(parseTasbihTarget(' ١٠٠ '), 100);
    expect(parseTasbihTarget('۳۳'), 33);
    expect(parseTasbihTarget('1٢۳'), 123);
    expect(parseTasbihTarget('0007'), 7);
    expect(parseTasbihTarget('1000000'), 1000000);
  });

  test('rejects invalid or excessive targets instead of defaulting', () {
    for (final value in [
      '',
      ' ',
      '0',
      '٠',
      '-1',
      '+1',
      '1.5',
      '١٫٥',
      '1 2',
      'abc',
      '1e2',
      '1000001',
      '999999999999999999999999999999',
    ]) {
      expect(parseTasbihTarget(value), isNull, reason: value);
    }
  });
}
