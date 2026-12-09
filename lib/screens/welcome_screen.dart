import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../widgets/islamic_logo_painter.dart';
import '../theme/aya_design.dart';

class WelcomeScreen extends StatefulWidget {
  final StorageService storage;
  final VoidCallback onThemeChanged;
  final VoidCallback onComplete;

  const WelcomeScreen({
    super.key,
    required this.storage,
    required this.onThemeChanged,
    required this.onComplete,
  });

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final PageController _pageController = PageController();
  late AnimationController _logoController;
  int _currentPage = 0;

  static const _platform = MethodChannel('com.quran.aya/system');

  bool _wantAdhan = true;
  bool _locationGranted = false;
  bool _exactAlarmGranted = false;
  bool _notifGranted = false;
  bool _dndGranted = false;
  bool _fullScreenIntentGranted = true;
  int _androidSdkVersion = 24;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 25),
    )..repeat();
    _initSdkAndPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _logoController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Future.delayed(const Duration(milliseconds: 400), _checkAllPermissions);
    }
  }

  Future<void> _initSdkAndPermissions() async {
    try {
      final sdk =
          await _platform.invokeMethod<int>('getAndroidSdkVersion') ?? 24;
      _androidSdkVersion = sdk;
    } catch (_) {
      _androidSdkVersion = 24;
    }
    await _checkAllPermissions();
  }

  Future<void> _checkAllPermissions() async {
    final gpsPerm = await Geolocator.checkPermission();
    final locOk =
        gpsPerm == LocationPermission.always ||
        gpsPerm == LocationPermission.whileInUse;
    final notifOk = await NotificationService().checkPermissions();
    final dndOk = await _platform.invokeMethod<bool>('checkNotificationPolicyAccess') ?? false;
    final exactAlarmOk = await _platform.invokeMethod<bool>(
      'checkExactAlarmPermission',
    ) ??
        false;
    // Android 14+ decides this one per app: the store revokes it for apps it
    // does not treat as alarm apps, and without it the adhan screen cannot open
    // over the lock screen. A null answer means the platform has no such
    // setting, which is every version before 14.
    bool fsiOk = true;
    if (_androidSdkVersion >= 34) {
      try {
        fsiOk = await _platform.invokeMethod<bool>(
              'checkFullScreenIntentPermission',
            ) ??
            true;
      } catch (_) {
        fsiOk = true;
      }
    }
    if (mounted) {
      setState(() {
        _locationGranted = locOk;
        _notifGranted = notifOk;
        _dndGranted = dndOk;
        _exactAlarmGranted = exactAlarmOk;
        _fullScreenIntentGranted = fsiOk;
      });
    }
  }

  Future<void> _requestLocation() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
      } else if (perm == LocationPermission.denied) {
        await Geolocator.requestPermission();
        await _checkAllPermissions();
      }
    } catch (_) {}
  }

  Future<void> _requestNotif() async {
    try {
      await NotificationService().requestPermissions();
      await _checkAllPermissions();
    } catch (_) {}
  }

  Future<void> _requestDnd() async {
    try {
      setState(() => _dndGranted = false);
      await _platform.invokeMethod('requestNotificationPolicyAccess');
      await _checkAllPermissions();
    } catch (_) {}
  }

  Future<void> _requestExactAlarm() async {
    try {
      setState(() => _exactAlarmGranted = false);
      await _platform.invokeMethod('requestExactAlarmPermission');
      await _checkAllPermissions();
    } catch (_) {}
  }

  Future<void> _requestFullScreenIntent() async {
    try {
      setState(() => _fullScreenIntentGranted = false);
      await _platform.invokeMethod('requestFullScreenIntentPermission');
      await _checkAllPermissions();
    } catch (_) {}
  }

  void _onProceedClick() {
    if (!_wantAdhan) {
      _finishOnboarding();
      return;
    }

    final alarmRequired = _androidSdkVersion >= 31;
    final fsiRequired = _androidSdkVersion >= 34;
    final allGood =
        _locationGranted &&
        _notifGranted &&
        (!alarmRequired || _exactAlarmGranted) &&
        (!fsiRequired || _fullScreenIntentGranted);
    if (allGood) {
      _finishOnboarding();
      return;
    }

    final cardColor = Theme.of(context).cardColor;
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Aya.goldMid),
            const SizedBox(width: 8),
            Text(
              "صلاحيات غير مكتملة",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          "تحذير: إذا واصلت بدون تفعيل صلاحيات الموقع والتنبيهات، فقد لا يتم تشغيل الأذان في موعده بدقة في الخلفية أو عند قفل الهاتف. هل تود المتابعة على أي حال؟",
          style: const TextStyle(height: 1.5, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              "الرجوع وتفعيلها",
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Aya.danger,
              foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              _finishOnboarding();
            },
            child: Text(
              "متابعة على أي حال",
            ),
          ),
        ],
      ),
    );
  }

  /// Preference writes are fire and forget. They are read back from prefs
  /// later, so they must never stand between the button and the app.
  void _saveSilently(Future<bool> write) {
    unawaited(write.catchError((Object _) => false));
  }

  void _finishOnboarding() {
    widget.onComplete();

    _saveSilently(widget.storage.setBool('first_time_v2', false));

    if (!_wantAdhan) {
      _saveSilently(widget.storage.setString('pre_adhan_alert_mode', 'off'));
      _saveSilently(widget.storage.setString('adhan_alert_mode', 'off'));
      _saveSilently(widget.storage.setBool('morning_azkar_reminder', false));
      _saveSilently(widget.storage.setBool('evening_azkar_reminder', false));
      _saveSilently(widget.storage.setBool('todays_verse_reminder', false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (page) {
                      setState(() {
                        _currentPage = page;
                      });
                    },
                    children: [
                      _buildWelcomeSlide(theme, isDark),
                      _buildFeaturesSlide(theme, isDark),
                      _buildPermissionsSlide(theme, isDark),
                    ],
                  ),
                ),
                _buildBottomControls(theme, isDark),
              ],
            ),
            if (_currentPage < 2)
              Positioned.directional(
                textDirection: Directionality.of(context),
                start: 16,
                top: 12,
                child: TextButton(
                  onPressed: () => _pageController.animateToPage(
                    2,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.ease,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  child: const Text(
                    'تخطي',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSlide(ThemeData theme, bool isDark) {
    final primaryColor = theme.colorScheme.primary;
    final subtextColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Aya.textSecondary : Colors.black54);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),
          // Glowing Animated Custom Vector Logo
          AnimatedBuilder(
            animation: _logoController,
            builder: (context, child) {
              return Container(
                width: 150,
                height: 220,
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 
                        0.06 + 0.04 * sin(_logoController.value * 2 * pi),
                      ),
                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: CustomPaint(
                  painter: IslamicLogoPainter(
                    animationValue: _logoController.value,
                    color: primaryColor,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 48),
          Text(
            'الندى',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: Aya.tracking(4),
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'قطرة طمأنينة كل يوم',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: subtextColor,
              letterSpacing: Aya.tracking(1.5),
            ),
          ),
          const Spacer(),
          Text(
            'أوقات صلاة دقيقة للغاية، وتلاوات صوتية عطرة، وتحديد اتجاه القبلة، والأذكار اليومية في تصميم فاخر يدعم الوضعين الداكن والفاتح.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: subtextColor.withValues(alpha: 0.8),
              height: 1.5,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildFeaturesSlide(ThemeData theme, bool isDark) {
    final primaryColor = theme.colorScheme.primary;
    final subtextColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Aya.textSecondary : Colors.black54);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            "ماذا يقدم التطبيق",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "رفيقك الإسلامي المتكامل",
            style: TextStyle(
              fontSize: 14,
              color: subtextColor,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              shrinkWrap: true,
              children: [
                _buildFeatureRow(
                  theme: theme,
                  icon: Icons.access_time_filled,
                  title: 'مواقيت الصلاة والأذان',
                  description: 'مواقيت دقيقة وأذان مع اختيار القراء ونداء قبل الأذان.',
                ),
                const SizedBox(height: 14),
                _buildFeatureRow(
                  theme: theme,
                  icon: Icons.menu_book_rounded,
                  title: 'القرآن الكريم',
                  description: 'تلاوة برواية حفص وتفسير ميسر وتحفيظ آية بآية.',
                ),
                const SizedBox(height: 14),
                _buildFeatureRow(
                  theme: theme,
                  icon: Icons.history_edu,
                  title: 'السيرة وقصص الأنبياء',
                  description: 'سيرة النبي ﷺ وقصص الأنبياء كاملة، تعمل دون اتصال.',
                ),
                const SizedBox(height: 14),
                _buildFeatureRow(
                  theme: theme,
                  icon: Icons.calendar_month,
                  title: 'رمضان والمناسبات',
                  description: 'تنبيهات الإمساك والإفطار والتذكير بالمناسبات الإسلامية.',
                ),
                const SizedBox(height: 14),
                _buildFeatureRow(
                  theme: theme,
                  icon: Icons.spa,
                  title: 'الأذكار اليومية',
                  description: 'أذكار الصباح والمساء والنوم والصلاة مع إمكانية إضافة أذكارك الخاصة.',
                ),
                const SizedBox(height: 14),
                _buildFeatureRow(
                  theme: theme,
                  icon: Icons.wifi_off,
                  title: 'بدون اتصال بالإنترنت',
                  description: 'كل شيء يعمل بدون إنترنت: قرآن، أذكار، مواقيت، أذان.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow({
    required ThemeData theme,
    required IconData icon,
    required String title,
    required String description,
  }) {
    final primaryColor = theme.colorScheme.primary;
    final textColor = theme.textTheme.bodyLarge?.color ?? Colors.black87;
    final subtextColor = theme.textTheme.bodyMedium?.color ?? Colors.black54;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: primaryColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(
                    color: subtextColor,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsSlide(ThemeData theme, bool isDark) {
    final primaryColor = theme.colorScheme.primary;
    final subtextColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Aya.textSecondary : Colors.black54);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.security_rounded,
            color: primaryColor,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            "صلاحيات النظام المطلوبة",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "لتشغيل الأذان والمواقيت بدقة والتنبيهات في الخلفية",
            style: TextStyle(
              fontSize: 13,
              color: subtextColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Adhan Toggle Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.dividerColor.withValues(alpha: 0.12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _wantAdhan
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_rounded,
                  color: _wantAdhan ? primaryColor : Aya.textTertiary,
                  size: 24,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "تفعيل الأذان والتنبيهات",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _wantAdhan
                            ? ("ستتلقى تنبيهات الأذان والأذكار")
                            : ("لن يتم تشغيل أي تنبيهات أو أذان"),
                        style: TextStyle(
                          fontSize: 12,
                          color: subtextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _wantAdhan,
                  activeThumbColor: primaryColor,
                  onChanged: (val) {
                    setState(() => _wantAdhan = val);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Permission Cards List
          Expanded(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 250),
              opacity: _wantAdhan ? 1.0 : 0.4,
              child: IgnorePointer(
                ignoring: !_wantAdhan,
                child: ListView(
                  children: [
                    _buildPermissionItem(
                      icon: Icons.location_on_rounded,
                      title: "صلاحية الموقع (GPS)",
                      description: "لحساب مواقيت الصلاة واتجاه القبلة بدقة",
                      isGranted: _locationGranted,
                      onRequest: _requestLocation,
                    ),
                    const SizedBox(height: 10),
                    _buildPermissionItem(
                      icon: Icons.notifications_rounded,
                      title: "إشعارات النظام",
                      description: "لعرض الإشعارات والتنبيهات على الشاشة",
                      isGranted: _notifGranted,
                      onRequest: _requestNotif,
                    ),
                    const SizedBox(height: 10),
                    if (_androidSdkVersion >= 31) ...[
                      _buildPermissionItem(
                        icon: Icons.alarm_rounded,
                        title: "جدولة التنبيهات الدقيقة",
                        description: "ضروري لتشغيل الأذان في موعده بدقة في الخلفية",
                        isGranted: _exactAlarmGranted,
                        onRequest: _requestExactAlarm,
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (_androidSdkVersion >= 34) ...[
                      _buildPermissionItem(
                        icon: Icons.fullscreen_rounded,
                        title: "شاشة الأذان فوق شاشة القفل",
                        description: "بدونها يظهر الأذان كإشعار عادي ولا تظهر شاشة الأذان والقفل مغلق",
                        isGranted: _fullScreenIntentGranted,
                        onRequest: _requestFullScreenIntent,
                      ),
                      const SizedBox(height: 10),
                    ],
                    _buildPermissionItem(
                      icon: Icons.do_not_disturb_on_rounded,
                      title: "الوضع الصامت التلقائي (DND)",
                      description: "لتفعيل الوضع الصامت تلقائياً أثناء الصلاة وإعادته",
                      isGranted: _dndGranted,
                      onRequest: _requestDnd,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionItem({
    required IconData icon,
    required String title,
    required String description,
    required bool isGranted,
    required VoidCallback onRequest,
    bool requiresPrior = false,
    String? priorLabel,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtextColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Aya.textSecondary : Colors.black54);

    return Card(
      color: theme.cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isGranted
                    ? Aya.gold.withValues(alpha: 0.12)
                    : theme.colorScheme.primary.withValues(alpha: 0.08),
              ),
              child: Icon(
                icon,
                color: isGranted ? Aya.gold : theme.colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.start,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    requiresPrior && priorLabel != null
                        ? priorLabel
                        : description,
                    style: TextStyle(
                      color: requiresPrior ? Aya.goldMid : subtextColor,
                      fontSize: 11,
                      height: 1.3,
                    ),
                    textAlign: TextAlign.start,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            isGranted
                ? GestureDetector(
                    onTap: onRequest,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle, color: Aya.gold, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          "إدارة",
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                : TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: requiresPrior ? null : onRequest,
                    child: Text(
                      "تفعيل",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls(ThemeData theme, bool isDark) {
    final primaryColor = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Indicator dots. Each is a 44px tap target that jumps to its page,
          // so the carousel is navigable without guessing at a swipe.
          Row(
            children: List.generate(3, (index) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.ease,
                ),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: Container(
                      width: _currentPage == index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _currentPage == index
                            ? primaryColor
                            : primaryColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),

          // Next / Get Started Button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: theme.colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              if (_currentPage < 2) {
                _pageController.nextPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.ease,
                );
              } else {
                _onProceedClick();
              }
            },
            child: Text(
              _currentPage == 2
                  ? 'ابدأ الآن'
                  : 'التالي',
            ),
          ),
        ],
      ),
    );
  }
}
