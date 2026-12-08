import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import 'welcome_screen.dart';
import 'main_scaffold.dart';
import '../widgets/islamic_logo_painter.dart';
import '../theme/aya_design.dart';

class SplashScreen extends StatefulWidget {
  final StorageService storage;
  final VoidCallback onThemeChanged;

  const SplashScreen({
    super.key,
    required this.storage,
    required this.onThemeChanged,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  /// The splash is a brand beat, not a waiting room. There is no separate
  /// display timer: the screen leaves the moment the app is ready and this
  /// short intro has settled, whichever of the two is later. Set this to
  /// Duration.zero for an instant handoff.
  static const Duration _introDuration = Duration(milliseconds: 450);

  late AnimationController _controller;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _textFadeAnimation;

  bool _introDone = false;
  bool _ready = false;
  bool _isFirstTime = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    // Warm the Quran database while the splash is on screen, so opening the
    // surah list finds an open database instead of a spinner in front of a
    // cold one. Nothing waits on it.
    unawaited(DatabaseService.getInstance());

    _controller = AnimationController(vsync: this, duration: _introDuration);

    // The mark and the name come in on the same beat. Staging them made the
    // splash read as slow, so both start at zero and land together.
    _logoScaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
      ),
    );

    _textFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _introDone = true;
        _leaveSplash();
      }
    });
    _controller.forward();

    // Nothing may hold the splash: the intro hands over on its own even if a
    // preference write or any other future stalls.
    Future<void>.delayed(
      _introDuration + const Duration(milliseconds: 700),
      () {
        if (!mounted) return;
        _ready = true;
        _leaveSplash();
      },
    );

    _prepare();
  }

  /// Everything the first real screen needs. It runs alongside the intro
  /// instead of after it.
  Future<void> _prepare() async {
    try {
      _isFirstTime = widget.storage.getBool(
        'first_time_v2',
        defaultValue: true,
      );
      if (_isFirstTime && widget.storage.getString('lang_code').isEmpty) {
        // Auto-detect language
        final locale = Platform.localeName.toLowerCase();
        final detectedLang = locale.startsWith('ar') ? 'ar' : 'en';
        // Fire and forget: the language is applied in memory on the next line
        // and the write is read back from prefs later, so it must never gate
        // the handoff.
        unawaited(
          widget.storage
              .setString('lang_code', detectedLang)
              .catchError((Object _) => false),
        );
        TranslationService.setLanguage(detectedLang);
        widget.onThemeChanged(); // Update main directionality instantly
      }
    } finally {
      _ready = true;
      _leaveSplash();
    }
  }

  void _leaveSplash() {
    if (!mounted || _navigated || !_ready || !_introDone) return;
    _navigated = true;

    // Hand over in a single frame. No fade, no scale, no crossfade: nothing of
    // the home screen may be painted while the splash is still on screen.
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => _isFirstTime
            ? WelcomeScreen(
                storage: widget.storage,
                onThemeChanged: widget.onThemeChanged,
                onComplete: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MainScaffold(
                        storage: widget.storage,
                        onThemeChanged: widget.onThemeChanged,
                      ),
                    ),
                  );
                },
              )
            : MainScaffold(
                storage: widget.storage,
                onThemeChanged: widget.onThemeChanged,
              ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            child,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF138A6B), Color(0xFF073A2D)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Arch + crescent mark, with the app name inside the arch
              ScaleTransition(
                scale: _logoScaleAnimation,
                child: SizedBox(
                  width: 242,
                  height: 456,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Only the mark follows the animation value; the rest of
                      // the splash is built once instead of every frame.
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return CustomPaint(
                            size: const Size(242, 456),
                            painter: IslamicLogoPainter(
                              animationValue: _controller.value,
                              color: Aya.gold,
                            ),
                          );
                        },
                      ),
                      FadeTransition(
                        opacity: _textFadeAnimation,
                        child: Align(
                          alignment: const Alignment(0, 0.20),
                          child: Text(
                            TranslationService.t('app_title'),
                            style: const TextStyle(
                              // The one exception to the scripture rule: the
                              // wordmark, «الندى», carries no harakat, so the
                              // display face is safe here. Do not move any other
                              // Arabic onto it, and do not delete the guard test
                              // in test/scripture_face_test.dart to make a build
                              // pass: it fails on every other raw 'Amiri'.
                              fontFamily: Aya.displayFamily,
                              fontSize: 52,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              color: Color(0xFFFBF6E9),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 26),
              FadeTransition(
                opacity: _textFadeAnimation,
                child: Text(
                  TranslationService.t('welcome_spiritual_companion'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: Aya.tracking(1.2),
                    color: Color(0xFFBFE3D5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
