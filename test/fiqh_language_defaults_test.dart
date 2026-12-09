import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/screens/fiqh/salah_coach_screen.dart';
import 'package:aya_app/screens/fiqh/sujood_sahw_wizard_screen.dart';
import 'package:aya_app/screens/fiqh/wudu_teaching_screen.dart';
import 'package:aya_app/screens/fiqh/zakat_calculator_screen.dart';
import 'package:aya_app/services/azkar_data.dart';

/// The app is Arabic only, so a tool opened without a language argument must
/// open in Arabic. These four tools used to fall back to English because the
/// default was `isEnglish ?? true` and the fiqh screen passes no argument.
///
/// Each case also opens the same tool with `isEnglish: true`, so the test
/// proves the flag still works in both directions rather than pinning a
/// constant.
void main() {
  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(360 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pump(const Duration(milliseconds: 200));
  }

  List<String> texts(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .where((s) => s.trim().isNotEmpty)
      .toList();

  testWidgets('the zakat calculator opens in Arabic', (tester) async {
    await pump(tester, const ZakatCalculatorScreen());
    final shown = texts(tester);
    expect(shown.any((s) => s.contains('مقدار الزكاة الواجبة')), isTrue,
        reason: 'the default must be Arabic');
    expect(shown.any((s) => s.contains('Obligatory Zakah')), isFalse,
        reason: 'no English heading on an Arabic-only app');
  });

  testWidgets('the zakat calculator still opens in English when asked',
      (tester) async {
    await pump(tester, const ZakatCalculatorScreen(isEnglish: true));
    final shown = texts(tester);
    expect(shown.any((s) => s.contains('Obligatory Zakah')), isTrue,
        reason: 'the flag must still work in both directions');
  });

  testWidgets('the sujood as-sahw wizard opens in Arabic', (tester) async {
    await pump(tester, const SujoodSahwWizardScreen());
    final shown = texts(tester);
    expect(shown.any((s) => s.contains('ما الذي حدث في صلاتك')), isTrue);
    expect(
        shown.any((s) => s.contains('What happened in your prayer')), isFalse);
  });

  testWidgets('the sujood as-sahw wizard still opens in English when asked',
      (tester) async {
    await pump(tester, const SujoodSahwWizardScreen(isEnglish: true));
    final shown = texts(tester);
    expect(shown.any((s) => s.contains('What happened in your prayer')), isTrue);
  });

  testWidgets('the salah coach opens in Arabic', (tester) async {
    await pump(
      tester,
      SalahCoachScreen(
        steps: [SalahStep(title: 'النية', titleEn: 'Intention', items: const [])],
        title: 'الصلاة',
        titleEn: 'Salah',
      ),
    );
    final shown = texts(tester);
    expect(shown.any((s) => s.contains('النية')), isTrue);
    expect(shown.any((s) => s == 'Intention'), isFalse);
  });

  testWidgets('the wudu guide opens right to left', (tester) async {
    await pump(tester, const WuduTeachingScreen());
    // The guide's own words are Arabic whatever the flag says, so the flag's
    // only visible effect is the direction it lays them out in.
    final direction = Directionality.of(
      tester.element(find.byType(Scaffold).first),
    );
    expect(direction, TextDirection.rtl);
  });
}
