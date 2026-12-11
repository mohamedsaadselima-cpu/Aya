import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/database_service.dart';
import '../services/startup_log.dart';
import '../services/storage_service.dart';
import 'main_scaffold.dart';
import 'welcome_screen.dart';
import '../theme/aya_design.dart';

/// The launch has no screen of its own.
///
/// The app used to open on a green gradient with the arch mark and the
/// wordmark and hold it for half a second. That splash delayed the first
/// useful frame, matched neither palette, and was the first thing a reader saw
/// every time. What is left is a router: it paints the palette's own ground,
/// does the one read the first screen needs, and hands over in the same frame.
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

class _SplashScreenState extends State<SplashScreen> {
  bool _showDiagnostics = false;
  Timer? _diagnosticsTimer;
  Timer? _heartbeatTimer;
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
    // start being a wait, so say where the app got to.
    _diagnosticsTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || _navigated) return;
      StartupLog.mark('splash.diagnostics.shown');
      setState(() => _showDiagnostics = true);
    });
    // One line a second. If these stop, the isolate is blocked and the step
    // named on the last one is where.
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      StartupLog.mark('heartbeat step=${StartupLog.lastLine}');
      if (mounted && _showDiagnostics) setState(() {});
    });

    // Warm the Quran database off the critical path, so opening the surah list
    // finds an open database instead of a spinner in front of a cold one.
    unawaited(DatabaseService.getInstance());

    _prepare();
  }

  /// Everything the first real screen needs. There is no intro to run
  /// alongside it any more, so the handover happens as soon as this returns.
  Future<void> _prepare() async {
    try {
      _isFirstTime = widget.storage.getBool(
        'first_time_v2',
        defaultValue: true,
      );
    } finally {
      _ready = true;
      // Never push during the build of the first frame. The read above is
      // synchronous, so without this the handover would land inside the very
      // frame that is still building; one post-frame callback costs a single
      // frame and keeps the router honest.
      WidgetsBinding.instance.addPostFrameCallback((_) => _leaveSplash());
    }
  }

  void _leaveSplash() {
    if (!mounted || _navigated || !_ready) return;
    _navigated = true;
    StartupLog.mark('splash.leave firstTime=$_isFirstTime');

    // Hand over in a single frame. No fade, no scale, no crossfade: nothing of
    // the home screen may be painted while the launch frame is still up.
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The first frame is the palette's own ground, in whichever mode the app
    // is in. No gradient, no mark, no wordmark, nothing to look at and
    // nothing to wait for.
    return Scaffold(
      backgroundColor: Aya.ground,
      body: Stack(
        children: [
          const SizedBox.expand(),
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
