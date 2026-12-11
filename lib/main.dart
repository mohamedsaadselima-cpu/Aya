import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'services/push_service.dart';
import 'services/api_service.dart';
import 'services/audio_manager.dart';
import 'services/reciters_cache_service.dart';
import 'services/startup_log.dart';
import 'services/database_service.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'theme/aya_design.dart';
import 'theme/aya_theme.dart';
import 'theme/theme_controller.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // A widget that throws while it builds must not put its exception on the
  // screen. The details still reach the console and the startup log; the user
  // gets one quiet line where the failed card would have been.
  ErrorWidget.builder = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    return const AyaBuildFailureNotice();
  };

  // The first frame is a bootstrap screen, not the app: it paints the brand
  // green with a spinner and names the step startup is on, so a slow launch
  // looks slow and a stuck one shows where it stopped instead of sitting on a
  // green window with nothing on it.
  final status = ValueNotifier<BootStatus>(const BootStatus('بدء التشغيل'));
  runApp(BootstrapApp(status: status));

  await StartupLog.start();

  // The upstream project's MIT notice travels with the app here, on the
  // licences page, instead of as a visible credit on the About screen.
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/LICENSE');
    yield LicenseEntryWithLineBreaks(<String>[
      'aya_app',
      'Aya (upstream project, MIT)',
    ], license);
  });

  // The work runs behind the bootstrap screen, not in front of it: main
  // returns as soon as the screen is up.
  unawaited(_boot(status));
}

Future<void> _boot(ValueNotifier<BootStatus> status) async {
  try {
    status.value = const BootStatus('ترحيل الذاكرة المؤقتة');
    await StartupLog.write('main.migrateCacheToFiles.start');
    // Migrate huge caches from SharedPreferences to Files to fix startup memory lag
    await ApiService.migrateCacheToFiles();
    await StartupLog.write('main.migrateCacheToFiles.end');

    status.value = const BootStatus('تجهيز الإعدادات وقاعدة البيانات');
    await StartupLog.write('main.storage.start');
    final storage = await StorageService.getInstance();
    await StartupLog.write('main.storage.end');
    // The text check runs from here, behind the screen, not in front of it.
    DatabaseService.startQuranCheck();
    await StartupLog.write('main.quranCheck.started');

    status.value = const BootStatus('فحص القرّاء');
    // The reader shows the Hafs text, so a reciter stored for another reading
    // must not play against it. Disk-only, so startup stays offline.
    for (final key in const ['default_reciter', 'default_reciter_hafs']) {
      final stored = storage.getString(key);
      if (stored.isEmpty) continue;
      await StartupLog.write('main.reciter.check $key');
      if (await RecitersCacheService.isHafsReciter(stored, diskOnly: true)) {
        continue;
      }
      await storage.setString(key, 'ar.alafasy');
    }

    // Initialize Audio Manager
    AudioManager.instance.init(storage);

    await StartupLog.write('main.runApp');
    runApp(AyaApp(storage: storage));

    // Notification setup is the one part of startup that waits on the network:
    // the channels and the daily reminders are quick, but Firebase and the
    // topic subscription behind it are not, and nothing on screen needs any of
    // it. It starts after the first frame, so the home screen never waits for
    // it, and a phone with no network opens the app exactly the same and gets
    // its notifications when this finishes. Measured on the Dart side: the
    // notification step is about 80 ms of work and 29 calls into Android, so
    // the wait was never in the app's own work.
    unawaited(_startNotifications(storage));
  } catch (e, stack) {
    await StartupLog.write('main.error $e');
    status.value = BootStatus(
      'توقف التشغيل',
      error: '$e\n\n${stack.toString().split('\n').take(8).join('\n')}',
    );
  }
}

/// Local notification setup, then push, off the first-frame path.
///
/// Each half is caught on its own, so a push failure cannot take the prayer
/// reminders with it, and neither can keep the app from opening: by the time
/// this runs the home screen is already up.
Future<void> _startNotifications(StorageService storage) async {
  await initLocalNotifications(
    init: NotificationService().init,
    scheduleDhikrReminders: () =>
        NotificationService().scheduleDhikrReminders(storage),
  );
  try {
    await StartupLog.write('main.push.start');
    await PushService.instance.init();
    await StartupLog.write('main.push.end');
  } catch (e) {
    await StartupLog.write('main.push.failed $e');
  }
}

/// Local notification init, then the dhikr reminder top-up, in that order.
///
/// The top-up must not run before the plugin is initialized: its first
/// statement cancels on the plugin, and a cancel on an uninitialized plugin
/// throws, which used to be swallowed on the first frame and left the seven-day
/// stock of dhikr reminders quietly un-refilled. Both outcomes are logged, and
/// they are different lines, so a failure can never look like a success again.
@visibleForTesting
Future<void> initLocalNotifications({
  required Future<void> Function() init,
  required Future<void> Function() scheduleDhikrReminders,
  Future<void> Function(String)? log,
}) async {
  final Future<void> Function(String) write = log ?? StartupLog.write;
  try {
    await write('main.notifications.start');
    await init();
    await write('main.notifications.end');
  } catch (e) {
    // The plugin is not usable; touching it again would only throw again.
    await write('main.notifications.failed $e');
    return;
  }
  try {
    await scheduleDhikrReminders();
    await write('scaffold.dhikrReminders.ok');
  } catch (e) {
    await write('scaffold.dhikrReminders.failed $e');
  }
}

class AyaApp extends StatefulWidget {
  final StorageService storage;

  const AyaApp({super.key, required this.storage});

  @override
  State<AyaApp> createState() => _AyaAppState();
}

class _AyaAppState extends State<AyaApp> with WidgetsBindingObserver {
  void _updateTheme() {
    setState(() {});
    // The bars are a window property, not a painted widget: the annotation
    // under a route is only read while that route is on top, so the mode is
    // also applied straight to the window here.
    SystemChrome.setSystemUIOverlayStyle(Aya.systemBars);
  }

  @override
  void initState() {
    super.initState();
    // The palette is read before the first frame and repaints the app when it
    // changes: every token resolves through [ayaMode], so a switch in settings
    // reaches screens that were built long before it.
    ayaMode.value = resolveThemeChoice(
      ayaThemeChoiceFromStorage(widget.storage.getString(ayaThemeModeKey)),
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
    ayaMode.addListener(_updateTheme);
    WidgetsBinding.instance.addObserver(this);
  }

  /// «تلقائي» means the phone decides, so a change of the phone's own
  /// light/dark setting has to reach the palette while the app is open. The
  /// stored choice is read again here rather than cached, so a switch made on
  /// the home screen or in settings is always the one that counts.
  @override
  void didChangePlatformBrightness() {
    if (!mounted) return;
    final choice =
        ayaThemeChoiceFromStorage(widget.storage.getString(ayaThemeModeKey));
    if (choice != AyaThemeChoice.auto) return;
    ayaMode.value = resolveThemeChoice(
      choice,
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ayaMode.removeListener(_updateTheme);
    super.dispose();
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
          title: 'الندى',
          debugShowCheckedModeBanner: false,
          theme: themeData,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          navigatorObservers: <NavigatorObserver>[AyaSystemBarsObserver()],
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
              child: AyaSystemBars(
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child ?? const SizedBox.shrink(),
                ),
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

/// What the bootstrap screen is doing, or the error that stopped it.
class BootStatus {
  final String step;
  final String? error;

  const BootStatus(this.step, {this.error});
}

/// The app before the app: a green ground, a spinner and the step name, so
/// startup is never invisible. It hands over to [AyaApp] by a second runApp,
/// and if startup throws it stays on screen with the error and a button that
/// copies the breadcrumb file for sending on.
class BootstrapApp extends StatelessWidget {
  final ValueNotifier<BootStatus> status;

  const BootstrapApp({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'الندى',
      debugShowCheckedModeBanner: false,
      theme: buildAyaTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      navigatorObservers: <NavigatorObserver>[AyaSystemBarsObserver()],
      builder: (context, child) => AyaSystemBars(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: BootstrapScreen(status: status),
    );
  }
}

class BootstrapScreen extends StatelessWidget {
  final ValueNotifier<BootStatus> status;

  const BootstrapScreen({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F6C54), Color(0xFF073A2D)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ValueListenableBuilder<BootStatus>(
                valueListenable: status,
                builder: (context, value, _) => value.error == null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 34,
                            height: 34,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: Color(0xFFD4AF37),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            value.step,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFF4EBDD),
                              fontSize: 15,
                            ),
                          ),
                        ],
                      )
                    : SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'تعذّر تشغيل التطبيق',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFF4EBDD),
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'انسخ السجل وأرسله، فيه آخر خطوة وصل إليها التطبيق.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFF4EBDD),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0x33000000),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0x55D4AF37),
                                ),
                              ),
                              child: Text(
                                value.error!,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Color(0xFFF4EBDD),
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD4AF37),
                                foregroundColor: const Color(0xFF073A2D),
                              ),
                              onPressed: () async {
                                final log = await StartupLog.readFile();
                                await Clipboard.setData(ClipboardData(text: log));
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('تم نسخ السجل'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy_all, size: 18),
                              label: const Text('نسخ السجل'),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The system bars follow the surface under them.
///
/// The app paints its own background in both palettes and never told the
/// system which way round the icons go, so the platform kept its default and
/// the status bar drew light icons on the dew page: present, and invisible.
/// An [AnnotatedRegion] only covers the route it is under: a pushed route
/// paints its own layer above it and resolves to nothing, which is why the tab
/// pages were right and every screen opened from them was not. So the style is
/// applied three ways from one value, [Aya.systemBars]: here for the subtree,
/// from [AyaSystemBarsObserver] for every route as it becomes current, and from
/// the theme for every AppBar, which would otherwise install its own.
/// Re-applies the bar style whenever a route becomes current.
///
/// A route inserted above the app's [AyaSystemBars] covers its annotation, and
/// a new screen can forget to add one of its own. This observer cannot be
/// forgotten by a screen: it runs for pushes, replacements, pops back and
/// removals, including the route a dialog or a sheet is pushed as.
class AyaSystemBarsObserver extends NavigatorObserver {
  AyaSystemBarsObserver();

  void _apply() => SystemChrome.setSystemUIOverlayStyle(Aya.systemBars);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _apply();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _apply();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _apply();

  @override
  void didPopNext(Route<dynamic> newRoute, Route<dynamic> previousRoute) =>
      _apply();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _apply();
}

class AyaSystemBars extends StatelessWidget {
  const AyaSystemBars({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Aya.systemBars,
      child: child,
    );
  }
}
