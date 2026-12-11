import 'dart:io';
import 'dart:typed_data';

import 'package:aya_app/main.dart';
import 'package:aya_app/screens/main_scaffold.dart';
import 'package:aya_app/screens/tasbih_screen.dart';
import 'package:aya_app/services/storage_service.dart';
import 'package:aya_app/theme/aya_design.dart';
import 'package:aya_app/theme/aya_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The status bar icons have to be dark on the dew page and light on the night
/// one, on every route. They were right on the screens that draw no AppBar and
/// white on the screens that do, because an AppBar installs its own
/// SystemUiOverlayStyle and, over a transparent background, it has no colour to
/// read and guesses light. These tests resolve the style the same way the app
/// does, so a route that drifts fails here instead of on a phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The app's own faces: with a fallback the screens measure wider than they
  // do on a phone and report overflows that are not there.
  setUpAll(() async {
    for (final List<String> face in <List<String>>[
      <String>['KFGQPC Hafs', 'assets/fonts/KFGQPC-Hafs-V30.ttf'],
      <String>['NotoNaskhArabic', 'assets/fonts/NotoNaskhArabic-Variable.ttf'],
      <String>['Amiri', 'assets/fonts/Amiri-Regular.ttf'],
      <String>['Inter', 'assets/fonts/Inter-Regular.ttf'],
    ]) {
      final File f = File(face[1]);
      final FontLoader loader = FontLoader(face[0])
        ..addFont(Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(f.readAsBytesSync())),
        ));
      await loader.load();
    }
  });

  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    storage = await StorageService.getInstance();
    ayaMode.value = AyaMode.dew;
  });

  tearDown(() {
    ayaMode.value = AyaMode.dew;
  });

  Future<void> pumpRoute(WidgetTester tester, Widget home) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAyaTheme(),
        locale: const Locale('ar'),
        supportedLocales: const <Locale>[Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (BuildContext context, Widget? child) => AyaSystemBars(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: home,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  /// The shell and the screens arm real timers (the hadith reclaim, the
  /// location lookup). Drain them so a passing assertion is not reported as a
  /// failure over a pending timer.
  Future<void> drain(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(seconds: 11));
  }

  /// The mode, the tokens and the resolved bars all have to agree.
  void expectBars(AyaMode mode) {
    ayaMode.value = mode;
    final bool dark = mode == AyaMode.dark;
    final SystemUiOverlayStyle style = Aya.systemBars;
    expect(style.statusBarIconBrightness, dark ? Brightness.light : Brightness.dark);
    // iOS reads statusBarBrightness with the opposite meaning to Android's
    // statusBarIconBrightness; the two must not disagree.
    expect(style.statusBarBrightness, dark ? Brightness.dark : Brightness.light);
    expect(style.systemNavigationBarIconBrightness,
        dark ? Brightness.light : Brightness.dark);
  }

  test('the tokens resolve for both modes', () {
    expectBars(AyaMode.dew);
    expectBars(AyaMode.dark);
  });

  testWidgets('the shell resolves the bars from the mode', (WidgetTester tester) async {
    for (final AyaMode mode in <AyaMode>[AyaMode.dew, AyaMode.dark]) {
      ayaMode.value = mode;
      await pumpRoute(tester, MainScaffold(storage: storage, onThemeChanged: () {}));
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        mode == AyaMode.dark ? Brightness.light : Brightness.dark,
        reason: 'shell in $mode',
      );
    }
    await drain(tester);
  });

  /// A route pushed above the shell resolves the bars itself.
  ///
  /// This is the case that was broken: a pushed route paints its own layer
  /// above the app's annotation and, with no AppBar to supply one, resolves to
  /// nothing. The sentinel sets the wrong answer first, so a route that
  /// resolves nothing keeps the wrong answer and fails here.
  testWidgets('a pushed route resolves the bars from the mode',
      (WidgetTester tester) async {
    for (final AyaMode mode in <AyaMode>[AyaMode.dew, AyaMode.dark]) {
      ayaMode.value = mode;
      final GlobalKey<NavigatorState> nav = GlobalKey<NavigatorState>();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAyaTheme(),
          navigatorKey: nav,
          locale: const Locale('ar'),
          supportedLocales: const <Locale>[Locale('ar')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          navigatorObservers: <NavigatorObserver>[AyaSystemBarsObserver()],
          builder: (BuildContext context, Widget? child) => AyaSystemBars(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ));
      nav.currentState!.push(MaterialPageRoute<void>(
        builder: (BuildContext _) => const Scaffold(
          appBar: null,
          body: Center(child: Text('صفحة')),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        mode == AyaMode.dark ? Brightness.light : Brightness.dark,
        reason: 'pushed route in ${mode.name}',
      );
    }
    await drain(tester);
  });

  testWidgets('a route with its own AppBar resolves the bars from the mode',
      (WidgetTester tester) async {
    for (final AyaMode mode in <AyaMode>[AyaMode.dew, AyaMode.dark]) {
      ayaMode.value = mode;
      await pumpRoute(tester, TasbihScreen(storage: storage));
      expect(
        SystemChrome.latestStyle?.statusBarIconBrightness,
        mode == AyaMode.dark ? Brightness.light : Brightness.dark,
        reason: 'AppBar route in $mode',
      );
    }
    await drain(tester);
  });
}
