import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/database_service.dart';
import '../services/startup_log.dart';
import '../services/storage_service.dart';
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

  bool _showDiagnostics = false;
  Timer? _diagnosticsTimer;
  Timer? _heartbeatTimer;
  bool _introDone = false;
  bool _ready = false;
  bool _isFirstTime = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    StartupLog.mark('splash.initState');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StartupLog.mark('splash.firstFrame');
    });
    // Two seconds on this screen is long enough to stop being a brand beat and
    // start being a wait, so say where the app got to. The button puts the
    // whole log on the clipboard in one tap.
    _diagnosticsTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || _navigated) return;
      StartupLog.mark('splash.diagnostics.shown');
      setState(() => _showDiagnostics = true);
    });
    // One line a second. If these stop, the isolate is blocked and the step
    // named on the last one is where; if they keep coming while the splash
    // stays, nothing is blocked and the fault is the ticker or the handover.
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      StartupLog.mark('heartbeat step=${StartupLog.lastLine}');
      if (mounted && _showDiagnostics) setState(() {});
    });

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

    // Nothing may hold the splash, and that includes the animation itself. The
    // handover needs both flags, and _introDone is only ever set by the
    // controller's completed status, so a controller that never ticks made this
    // timeout useless: the one case it exists for was the one case it could not
    // cover. It now finishes the intro itself before it leaves.
    Future<void>.delayed(
      const Duration(seconds: 3),
      () {
        if (!mounted) return;
        StartupLog.mark('splash.timeout');
        if (!_introDone) {
          _introDone = true;
          // Paint the finished state, so a handover this way never leaves the
          // wordmark at zero opacity for the frames it is still on screen.
          if (_controller.value < 1.0) _controller.value = 1.0;
        }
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
    } finally {
      _ready = true;
      _leaveSplash();
    }
  }

  void _leaveSplash() {
    if (!mounted || _navigated || !_ready || !_introDone) return;
    _navigated = true;
    StartupLog.mark('splash.leave firstTime=$_isFirstTime');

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
    _diagnosticsTimer?.cancel();
    _heartbeatTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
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
                          // Only the mark follows the animation value; the rest
                          // of the splash is built once instead of every frame.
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
                                'الندى',
                                style: const TextStyle(
                                  // The one exception to the scripture rule: the
                                  // wordmark, «الندى», carries no harakat, so the
                                  // display face is safe here. Do not move any
                                  // other Arabic onto it, and do not delete the
                                  // guard test in test/scripture_face_test.dart to
                                  // make a build pass: it fails on every other
                                  // raw 'Amiri'.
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
                      'قطرة طمأنينة كل يوم',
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
          // The splash is where a stalled launch has to be readable: if the
          // stall is after this screen, this panel is the only thing a reader
          // can reach.
          if (_showDiagnostics)
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xCC073A2D),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x66D4AF37)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'التشغيل يبطؤ. آخر خطوة وصل إليها التطبيق:',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFF4EBDD), fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    for (final line in StartupLog.tail(4))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          line,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFBFE3D5),
                            fontSize: 9,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFD4AF37),
                      ),
                      onPressed: () async {
                        final log = await StartupLog.readFile();
                        await Clipboard.setData(ClipboardData(text: log));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ السجل')),
                        );
                      },
                      icon: const Icon(Icons.copy_all, size: 16),
                      label: const Text(
                        'نسخ السجل',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
