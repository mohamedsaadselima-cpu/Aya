import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'repo.dart';
import 'screens/home.dart';
import 'theme.dart';
import 'widgets/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: C.ground,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  final prefs = await SharedPreferences.getInstance();
  runApp(NasrApp(repo: BookingsRepo(prefs)));
}

/// The whole app shell: RTL, Arabic locale, dark gold theme.
Widget buildApp({required BookingsRepo repo, Widget home = const HomeScreen()}) {
  return RepoScope(
    repo: repo,
    child: MaterialApp(
      title: 'النصر',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: kFont,
        scaffoldBackgroundColor: C.ground,
        canvasColor: C.ground,
        colorScheme: const ColorScheme.dark(
          primary: C.gold,
          onPrimary: C.onGold,
          secondary: C.gold,
          surface: C.ground,
          onSurface: C.text,
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: C.gold,
          selectionColor: C.goldSoft,
          selectionHandleColor: C.gold,
        ),
        dividerTheme: const DividerThemeData(color: C.goldSoft, thickness: 1, space: 1),
        splashFactory: InkRipple.splashFactory,
        appBarTheme: const AppBarTheme(backgroundColor: C.ground, elevation: 0),
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: home,
    ),
  );
}

class NasrApp extends StatelessWidget {
  const NasrApp({super.key, required this.repo});
  final BookingsRepo repo;

  @override
  Widget build(BuildContext context) => buildApp(repo: repo);
}
