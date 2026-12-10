import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aya_app/screens/fiqh/salah_coach_screen.dart';
import 'package:aya_app/screens/salah_guide_screen.dart';
import 'package:aya_app/services/azkar_data.dart';

/// The coach shows one step per screen and takes its counter from the list
/// itself. These tests walk every step at 320 logical pixels in both
/// languages, which is where a long note beside a counter would overflow, and
/// then walk past the last step into the done state.
void main() {
  final steps = AzkarData.salahSteps;

  String digits(String value, bool arabic) {
    if (!arabic) return value;
    const western = '0123456789';
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (final char in value.split('')) {
      final position = western.indexOf(char);
      buffer.write(position >= 0 ? arabicDigits[position] : char);
    }
    return buffer.toString();
  }

  Future<void> walk(WidgetTester tester) async {
    const arabic = true;

    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: SalahCoachScreen(
          isEnglish: false,
          steps: AzkarData.salahSteps,
          title: 'كيفية الصلاة',
          titleEn: 'How to pray',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(steps, isNotEmpty);

    var openedDiff = false;

    for (var i = 0; i < steps.length; i++) {
      expect(
        find.text(digits('${i + 1} / ${steps.length}', arabic)),
        findsOneWidget,
        reason: 'the counter at step ${i + 1} must be its place in the list',
      );
      expect(
        find.text(arabic ? steps[i].title : steps[i].titleEn),
        findsOneWidget,
        reason: 'step ${i + 1} must be the one on screen',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'nothing may overflow at step ${i + 1}',
      );

      // The schools-differ note is shut until it is tapped, and opening it
      // must not overflow either.
      final diffText = arabic ? steps[i].diff : steps[i].diffEn;
      if (!openedDiff && diffText.isNotEmpty) {
        expect(find.text(diffText), findsNothing);
        // On a long step the note row sits below the fold, and a ListView does
        // not build what is off screen, so scroll to it the way a reader
        // would before tapping it.
        await tester.scrollUntilVisible(
          find.byKey(const Key('coach-diff')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('coach-diff')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(diffText),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text(diffText), findsOneWidget);
        expect(
          tester.takeException(),
          isNull,
          reason: 'the opened note must not overflow at step ${i + 1}',
        );
        openedDiff = true;

        // The step list keeps its scroll offset from one step to the next, so
        // put it back at the top where the counter and the title are.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const Key('coach-next')));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'nothing may overflow after leaving step ${i + 1}',
      );
    }

    // Past the last step: a done state, not a dead button, and its total is
    // the list's own length.
    expect(openedDiff, isTrue,
        reason: 'the walk must have opened at least one schools-differ note');
    expect(find.byKey(const Key('coach-restart')), findsOneWidget);
    expect(find.byKey(const Key('coach-next')), findsNothing,
        reason: 'a finished screen shows no dead Done button');
    expect(find.byKey(const Key('coach-back')), findsOneWidget,
        reason: 'Back stays, so the last step is one tap away');
    expect(
      find.textContaining(digits('${steps.length}', arabic)),
      findsWidgets,
      reason: 'the done state names the number of steps it walked',
    );
    expect(tester.takeException(), isNull);

    // The scrolling guide the coach replaces stays one tap away from the done
    // state, so nobody loses the list they liked.
    await tester.scrollUntilVisible(
      find.byKey(const Key('coach-guide')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('coach-guide')));
    await tester.pumpAndSettle();
    expect(find.byType(SalahGuideScreen), findsOneWidget,
        reason: 'the done state reaches the full prayer guide');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Back from the done state lands on the last step again.
    await tester.tap(find.byKey(const Key('coach-back')));
    await tester.pumpAndSettle();
    expect(
      find.text(digits('${steps.length} / ${steps.length}', arabic)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }

  testWidgets('the coach walks every step at 320px in Arabic', (tester) async {
    await walk(tester);
  });

  // Removing a card's English wording must not leave a hole: a reader outside
  // Arabic gets the Arabic body rather than an empty card. The Arabic-only
  // walk above never opened a list in English, so the «الشهيد» step, which has
  // no English body, went unseen.
  testWidgets('an English reader never meets a blank body', (tester) async {
    var fellBack = 0;

    Future<void> walkEnglish(List<SalahStep> steps) async {
      tester.view.physicalSize = const Size(320 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: SalahCoachScreen(
            key: UniqueKey(),
            isEnglish: true,
            steps: steps,
            title: 'كيفية الصلاة',
            titleEn: 'How to pray',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (var i = 0; i < steps.length; i++) {
        final step = steps[i];
        if (step.bodyEn.trim().isEmpty && step.body.isNotEmpty) fellBack++;
        final expected = step.bodyEn.trim().isEmpty ? step.body : step.bodyEn;
        if (expected.trim().isNotEmpty) {
          await tester.scrollUntilVisible(
            find.text(expected),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text(expected), findsWidgets,
              reason: 'step ${i + 1} (${step.title}) must show a body, '
                  'its own English one or the Arabic in its place');
          expect(tester.takeException(), isNull,
              reason: 'the fallback body must not overflow at step ${i + 1}');
        }
        await tester.tap(find.byKey(const Key('coach-next')));
        await tester.pumpAndSettle();
      }
    }

    await walkEnglish(AzkarData.salahSteps);
    await walkEnglish(AzkarData.salahMoreSteps);

    expect(fellBack, greaterThan(0),
        reason: 'the walk must include a step with no English body, '
            'or it proves nothing');
  });

  // The coach is the same screen for every prayer, so it must walk the list it
  // is handed. Handing it a non-fard prayer is the check: the counter, the
  // title and the step on screen all come from that list, not the fard one.
  testWidgets('the coach walks the list it is given, not the fard list',
      (tester) async {
    final steps = AzkarData.salahStepsIn('qiyam');
    expect(steps, isNotEmpty);
    expect(steps.length, isNot(AzkarData.salahSteps.length));

    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: SalahCoachScreen(
          isEnglish: false,
          steps: steps,
          title: 'قيام الليل',
          titleEn: 'Qiyam al-layl',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(
        find.descendant(
            of: find.byType(AppBar), matching: find.text('قيام الليل')),
        findsOneWidget,
        reason: 'the title is the caller\'s, not a fixed one');
    expect(find.text(digits('1 / ${steps.length}', true)), findsOneWidget,
        reason: 'the counter counts the list it was given');
    expect(find.text(steps.first.title), findsWidgets,
        reason: 'the first step on screen is that list\'s first step');
    expect(tester.takeException(), isNull);
  });
}
