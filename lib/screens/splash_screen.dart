import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../services/translation_service.dart';
import 'welcome_screen.dart';
import 'main_scaffold.dart';
import '../widgets/islamic_logo_painter.dart';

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
  late AnimationController _controller;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _textFadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    _logoScaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _textFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.9, curve: Curves.easeIn),
      ),
    );

    _controller.forward();

    // Navigate to next screen after animation completes
    Future.delayed(const Duration(milliseconds: 2800), () async {
      if (!mounted) return;

      final isFirstTime = widget.storage.getBool(
        'first_time_v2',
        defaultValue: true,
      );
      if (isFirstTime && widget.storage.getString('lang_code').isEmpty) {
        // Auto-detect language
        final locale = Platform.localeName.toLowerCase();
        final detectedLang = locale.startsWith('ar') ? 'ar' : 'en';
        await widget.storage.setString('lang_code', detectedLang);
        TranslationService.setLanguage(detectedLang);
        widget.onThemeChanged(); // Update main directionality instantly
      }

      void navigateToDestination() {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => isFirstTime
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(
                        begin: 1.02,
                        end: 1.0,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      }

      navigateToDestination();
    });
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
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Column(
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
                          CustomPaint(
                            size: const Size(242, 456),
                            painter: IslamicLogoPainter(
                              animationValue: _controller.value,
                              color: const Color(0xFFE5C158),
                            ),
                          ),
                          FadeTransition(
                            opacity: _textFadeAnimation,
                            child: Align(
                              alignment: const Alignment(0, 0.20),
                              child: Text(
                                TranslationService.t('app_title'),
                                style: const TextStyle(
                                  fontFamily: 'Amiri',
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
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: Color(0xFFBFE3D5),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
