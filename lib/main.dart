import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dorar_hadith_flutter/dorar_hadith_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'services/storage_service.dart';
import 'services/translation_service.dart';
import 'services/notification_service.dart';
import 'services/api_service.dart';
import 'services/audio_manager.dart';
import 'services/reciters_cache_service.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'theme/aya_theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The upstream project's MIT notice travels with the app here, on the
  // licences page, instead of as a visible credit on the About screen.
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/LICENSE');
    yield LicenseEntryWithLineBreaks(<String>[
      'aya_app',
      'Aya (upstream project, MIT)',
    ], license);
  });

  final supportDir = await getApplicationSupportDirectory();
  final dbDir = Directory('${supportDir.path}/dorar_databases');
  if (!dbDir.existsSync()) {
    dbDir.createSync(recursive: true);
  }

  // Workaround for dorar_hadith package bug where CacheDatabase tries to use Directory.current
  Directory.current = dbDir.path;

  await DorarHadithFlutter.ensureInitialized(databaseDirectory: dbDir);

  // Migrate huge caches from SharedPreferences to Files to fix startup memory lag
  await ApiService.migrateCacheToFiles();

  final storage = await StorageService.getInstance();
  TranslationService.setLanguage(
    storage.getString('lang_code', defaultValue: 'ar'),
  );

  // Initialize Notification Service
  final notifications = NotificationService();
  await notifications.init();

  // The reader shows the Hafs text, so a reciter stored for another reading
  // must not play against it. Disk-only, so startup stays offline.
  for (final key in const ['default_reciter', 'default_reciter_hafs']) {
    final stored = storage.getString(key);
    if (stored.isEmpty) continue;
    if (await RecitersCacheService.isHafsReciter(stored, diskOnly: true)) {
      continue;
    }
    await storage.setString(key, 'ar.alafasy');
  }

  // Initialize Audio Manager
  AudioManager.instance.init(storage);

  runApp(AyaApp(storage: storage));
}

class AyaApp extends StatefulWidget {
  final StorageService storage;

  const AyaApp({super.key, required this.storage});

  @override
  State<AyaApp> createState() => _AyaAppState();
}

class _AyaAppState extends State<AyaApp> {
  String _langCode = 'ar';

  @override
  void initState() {
    super.initState();
    _langCode = widget.storage.getString('lang_code', defaultValue: 'ar');
    TranslationService.setLanguage(_langCode);
  }

  void _updateTheme() {
    setState(() {
      _langCode = widget.storage.getString('lang_code', defaultValue: 'ar');
      TranslationService.setLanguage(_langCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        // One palette app-wide: the green ground, cream text and gold accent
        // from the design tokens, whatever the device theme or the stored
        // preset says.
        final themeData = buildAyaTheme().copyWith(
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: _FullSlidePageTransitionsBuilder(),
              TargetPlatform.iOS: _FullSlidePageTransitionsBuilder(),
            },
          ),
        );

        return MaterialApp(
          title: 'Al Nada - Islamic App',
          debugShowCheckedModeBanner: false,
          theme: themeData,
          locale: Locale(TranslationService.currentLanguage),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            // One clamp for the whole app: the layouts are built for the
            // system font size, not for the 2.0x some devices offer.
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: media.textScaler.clamp(
                  minScaleFactor: 0.85,
                  maxScaleFactor: 1.5,
                ),
              ),
              child: Directionality(
                textDirection: TranslationService.isArabic
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: SplashScreen(
            storage: widget.storage,
            onThemeChanged: _updateTheme,
          ),
        );
      },
    );
  }
}

/// A push where the incoming page and the outgoing page move together, so the
/// two of them always cover the whole screen. The Cupertino builder moved the
/// outgoing page only a third of the way, which left the surah list showing at
/// the edges of the reader for the whole animation and made opening a surah
/// look like the list was turning under it.
class _FullSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FullSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final Offset incomingFrom = rtl ? const Offset(-1, 0) : const Offset(1, 0);
    final Offset outgoingTo = rtl ? const Offset(1, 0) : const Offset(-1, 0);

    final Animation<Offset> enter = Tween<Offset>(
      begin: incomingFrom,
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.fastOutSlowIn)).animate(animation);
    final Animation<Offset> leave = Tween<Offset>(
      begin: Offset.zero,
      end: outgoingTo,
    ).chain(CurveTween(curve: Curves.fastOutSlowIn)).animate(secondaryAnimation);

    return SlideTransition(
      position: leave,
      child: SlideTransition(position: enter, child: child),
    );
  }
}
