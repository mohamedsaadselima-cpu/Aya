import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasr_paint/main.dart';
import 'package:nasr_paint/models.dart';
import 'package:nasr_paint/repo.dart';
import 'package:nasr_paint/screens/confirm.dart';
import 'package:nasr_paint/screens/photos.dart';
import 'package:nasr_paint/screens/shop.dart';
import 'package:nasr_paint/screens/status.dart';
import 'package:nasr_paint/screens/times.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<BookingsRepo> makeRepo() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return BookingsRepo(prefs);
}

/// The Material icon font is not loaded in the test VM by default.
Future<void> loadIcons() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final file = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (!file.existsSync()) return;
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

Future<void> loadFonts() async {
  final loader = FontLoader('Almarai');
  loader.addFont(rootBundle.load('assets/fonts/Almarai-Regular.ttf'));
  loader.addFont(rootBundle.load('assets/fonts/Almarai-Bold.ttf'));
  loader.addFont(rootBundle.load('assets/fonts/Almarai-ExtraBold.ttf'));
  await loader.load();
}

/// 360dp wide phone, 800dp tall: the narrowest target.
void useSmallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() async {
    await loadFonts();
    await loadIcons();
  });

  testWidgets('home renders at 360dp', (tester) async {
    useSmallPhone(tester);
    final repo = await makeRepo();
    await tester.pumpWidget(buildApp(repo: repo));
    await tester.pumpAndSettle();
    expect(find.text('اختار الخدمة'), findsOneWidget);
    expect(find.text('احجز ميعاد'), findsOneWidget);
    expect(find.text('دهان كامل'), findsOneWidget);
    expect(find.text('حماية سيراميك'), findsOneWidget);
  });

  testWidgets('photos step renders at 360dp', (tester) async {
    useSmallPhone(tester);
    final repo = await makeRepo();
    await tester.pumpWidget(buildApp(
      repo: repo,
      home: PhotosScreen(draft: Draft(service: kServices[1])),
    ));
    await tester.pumpAndSettle();
    expect(find.text('الجنب الشمال'), findsOneWidget);
    expect(find.text('قريب من الخدش'), findsOneWidget);
  });

  testWidgets('day and time step renders at 360dp', (tester) async {
    useSmallPhone(tester);
    final repo = await makeRepo();
    await tester.pumpWidget(buildApp(
      repo: repo,
      home: TimesScreen(draft: Draft(service: kServices[1])),
    ));
    await tester.pumpAndSettle();
    expect(find.text('صباحاً'), findsOneWidget);
    expect(find.text('بعد الظهر'), findsOneWidget);
    expect(find.text('محجوز'), findsWidgets);
  });

  testWidgets('confirmation renders with a booking number', (tester) async {
    useSmallPhone(tester);
    final repo = await makeRepo();
    final draft = Draft(service: kServices[1])
      ..day = DateTime.now().add(const Duration(days: 1))
      ..slot = 540;
    await tester.pumpWidget(buildApp(repo: repo, home: ConfirmScreen(draft: draft)));
    await tester.pumpAndSettle();
    expect(find.text('تم الحجز'), findsOneWidget);
    expect(repo.all.where((b) => !b.sample).length, 1);
  });

  testWidgets('status renders three steps', (tester) async {
    useSmallPhone(tester);
    final repo = await makeRepo();
    final booking = repo.all.firstWhere((b) => b.status == BStatus.working);
    await tester.pumpWidget(buildApp(repo: repo, home: StatusScreen(booking: booking)));
    await tester.pumpAndSettle();
    expect(find.text('مستلم'), findsOneWidget);
    expect(find.text('تحت الشغل'), findsOneWidget);
    expect(find.text('جاهز'), findsOneWidget);
  });

  testWidgets('shop dashboard renders today bookings', (tester) async {
    useSmallPhone(tester);
    final repo = await makeRepo();
    await tester.pumpWidget(buildApp(repo: repo, home: const ShopScreen()));
    await tester.pumpAndSettle();
    expect(find.text('النهاردة'), findsWidgets);
    expect(find.text('أحمد سيد'), findsOneWidget);
  });

  testWidgets('full booking flow ends in the shop dashboard', (tester) async {
    useSmallPhone(tester);
    final repo = await makeRepo();
    await tester.pumpWidget(buildApp(repo: repo));
    await tester.pumpAndSettle();

    // Pick a service from the CTA sheet.
    await tester.tap(find.text('احجز ميعاد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حماية سيراميك').last);
    await tester.pumpAndSettle();

    // Photos step: mark the big slot.
    await tester.tap(find.text('الجنب الشمال'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    // Time step: take the first free slot, then continue.
    await tester.tap(find.text('كمّل الحجز'));
    await tester.pumpAndSettle();
    expect(find.text('تم الحجز'), findsOneWidget);

    await tester.tap(find.text('تابع حالة الحجز'));
    await tester.pumpAndSettle();
    expect(find.text('حالة الحجز'), findsOneWidget);

    // Back to home, then into the shop dashboard through the discreet entry.
    Navigator.of(tester.element(find.text('حالة الحجز'))).popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('shop-entry')));
    await tester.pumpAndSettle();
    expect(find.text('النهاردة'), findsWidgets);
    expect(find.text('عميل جديد'), findsWidgets);
    expect(repo.all.where((b) => !b.sample).length, 1);
  });

  testWidgets('shop confirm button moves a booking to under work', (tester) async {
    useSmallPhone(tester);
    final repo = await makeRepo();
    await tester.pumpWidget(buildApp(repo: repo, home: const ShopScreen()));
    await tester.pumpAndSettle();
    final before = repo.all.where((b) => b.status == BStatus.pending).length;
    await tester.tap(find.text('تأكيد').first);
    await tester.pumpAndSettle();
    expect(repo.all.where((b) => b.status == BStatus.pending).length, before - 1);
  });
}
