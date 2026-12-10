import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/theme/aya_theme.dart';
import 'package:aya_app/widgets/tasbih_share_card.dart';

/// The card a long press on the tasbih shares: the dhikr, the count reached,
/// and the app's name. Nothing else, and no personal name.
///
/// Run with --update-goldens to write the image:
///   flutter test --update-goldens test/tasbih_share_card_test.dart
Future<void> _loadFonts() async {
  const families = <String, List<String>>{
    'NotoSansArabic': <String>['assets/fonts/NotoSansArabic-Variable.ttf'],
    'NotoKufiArabic': <String>['assets/fonts/NotoKufiArabic-Variable.ttf'],
    'NotoNaskhArabic': <String>['assets/fonts/NotoNaskhArabic-Variable.ttf'],
    'Amiri': <String>[
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ],
    'Inter': <String>[
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
      'assets/fonts/Inter-Bold.ttf',
    ],
    'KFGQPC Hafs': <String>['assets/fonts/KFGQPC-Hafs-V30.ttf'],
    'ScheherazadeNew': <String>[
      'assets/fonts/ScheherazadeNew-Regular.ttf',
      'assets/fonts/ScheherazadeNew-Bold.ttf',
    ],
    'Scheherazade New': <String>['assets/fonts/ScheherazadeNew-Regular.ttf'],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final data = await rootBundle.load(path);
      loader.addFont(Future<ByteData>.value(data));
    }
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  testWidgets('the shared tasbih carries the dhikr, the count and the app', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        home: Scaffold(
          body: Center(
            child: TasbihShareCard(dhikrLabel: 'سبحان الله', count: 33),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('سبحان الله'), findsOneWidget);
    expect(find.text('33'), findsOneWidget);
    expect(find.text('تطبيق الندى'), findsOneWidget);

    await expectLater(
      find.byType(TasbihShareCard),
      matchesGoldenFile('goldens/tasbih_share_card.png'),
    );
  });

  testWidgets('the card still fits when the reader enlarges text', (
    tester,
  ) async {
    for (final scale in <double>[1.5, 2.0]) {
      await tester.binding.setSurfaceSize(const Size(400, 400));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAyaTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: TasbihShareCard(dhikrLabel: 'سبحان الله', count: 33),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester.takeException(),
        isNull,
        reason: 'the card overflows at a text scale of $scale',
      );
      expect(find.text('تطبيق الندى'), findsOneWidget);
    }
    addTearDown(() => tester.binding.setSurfaceSize(null));
  });

  test('no personal name can reach the card', () {
    final source = File(
      'lib/widgets/tasbih_share_card.dart',
    ).readAsStringSync();
    expect(source.contains('تطبيق الندى'), isTrue);
    // The owner's name, in either script, never goes on a shared image.
    for (final name in <String>['محمد', 'Mo ', 'Mohamed']) {
      expect(
        source.contains(name),
        isFalse,
        reason: 'the card may not carry a personal name ($name)',
      );
    }
  });

  test('the long press is wired and the tap still counts', () {
    final screen = File('lib/screens/tasbih_screen.dart').readAsStringSync();
    expect(
      screen.contains('onLongPress: _shareTasbihImage'),
      isTrue,
      reason: 'a long press on the tasbih has to share it',
    );
    expect(
      screen.contains('onTap: _increment'),
      isTrue,
      reason: 'a tap has to stay the count',
    );
    expect(
      screen.contains('RepaintBoundary(') && screen.contains('_shareCardKey'),
      isTrue,
      reason: 'the card has to be in the tree to be captured',
    );
    // The count itself is not changed by the press: the share reads _count and
    // writes nothing back.
    final share = screen.substring(
      screen.indexOf('Future<void> _shareTasbihImage() async {'),
    );
    expect(share.contains('_count++'), isFalse);
    expect(share.contains('_count ='), isFalse);
  });
}
