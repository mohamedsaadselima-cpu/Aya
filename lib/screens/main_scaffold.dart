import 'dart:async';
import '../services/startup_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/api_service.dart';
import '../services/offline_prayer_service.dart';
import '../services/audio_manager.dart';
import '../models/prayer_models.dart';
import '../widgets/audio_player_overlay.dart';
import 'dashboard_screen.dart';
import 'prayer_times_screen.dart';
import 'azkar_screen.dart';
import 'tasbih_screen.dart';
import 'more_screen.dart';
import '../widgets/aya_bottom_nav.dart';
import 'surah_reader/surah_pager_screen.dart';

class MainScaffold extends StatefulWidget {
  final StorageService storage;
  final VoidCallback onThemeChanged;

  const MainScaffold({
    super.key,
    required this.storage,
    required this.onThemeChanged,
  });

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold>
    with WidgetsBindingObserver {
  int _currentTab = 0;
  int _azkarInitialTab = 0;
  int _prayerInitialTab = 0;

  /// Tabs are built the first time they are shown and stay mounted after that,
  /// so the screens the user has not opened yet do not run their initState and
  /// first build in the same frames as the home screen.
  final Set<int> _builtTabs = <int>{0};

  DateTime? _lastPressedAt;
  StreamSubscription<String?>? _notificationSubscription;

  @override
  void initState() {
    super.initState();
    // Synchronous marks: if one of these never returns, the splash's panel
    // names it. The last line written is the one that did not finish.
    StartupLog.mark('scaffold.initState');
    WidgetsBinding.instance.addObserver(this);
    _loadLastBookmark();
    StartupLog.mark('scaffold.loadLastBookmark.called');
    _applyWakeLockOnLaunch();
    StartupLog.mark('scaffold.wakeLock.called');

    _notificationSubscription = NotificationService
        .selectNotificationStream
        .stream
        .listen((payload) {
          if (payload == null) return;
          if (payload == 'prayer_times') {
            setState(() {
              _currentTab = 1;
            });
          } else if (payload == 'azkar_morning') {
            _openAzkar(0);
          } else if (payload == 'azkar_evening') {
            _openAzkar(1);
          } else if (payload.startsWith('dhikr:')) {
            // A dhikr notification opens the section the dhikr came from, so
            // the source is on the card in front of the reader.
            final parts = payload.split(':');
            final tab = parts.length >= 2 ? int.tryParse(parts[1]) : null;
            _openAzkar(tab ?? 0);
          } else if (payload.startsWith('quran_verse')) {

            final parts = payload.split(':');
            if (parts.length >= 3) {
              final surahNum = int.tryParse(parts[1]);
              final ayahNum = int.tryParse(parts[2]);
              if (surahNum != null && ayahNum != null) {
                _navigateToSpecificVerse(surahNum, ayahNum);
              }
            }
          }
        });

    StartupLog.mark('scaffold.notificationStream.listening');
    // The dhikr reminder top-up used to run here, on the first frame, before
    // the notification plugin was initialized, so it threw and the error was
    // swallowed. It now runs at the end of startup's notification step, after
    // NotificationService().init() returns, and logs its own outcome.
    _fetchLocationOnOpen();
    StartupLog.mark('scaffold.location.called');
  }

  Future<void> _fetchLocationOnOpen() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        Position? position = await ApiService.getBestLocation();
        if (position == null) return;

        final lat = position.latitude;
        final lon = position.longitude;
        final prevLoc = widget.storage.getLocation();
        final prevLat = (prevLoc['latitude'] as num?)?.toDouble();
        final prevLon = (prevLoc['longitude'] as num?)?.toDouble();
        if (prevLoc['source'] != 'default' &&
            prevLat != null &&
            prevLon != null &&
            (lat - prevLat).abs() < 0.01 &&
            (lon - prevLon).abs() < 0.01) {
          return;
        }

        final address = await ApiService.reverseGeocode(lat, lon);
        final city =
            address['city'] ??
            ('موقعي');
        final country = address['country'] ?? 'GPS';

        await widget.storage.setLocation(city, country, lat, lon, 'gps');
        // The dashboard owns prayer times and alarms. This rebuild hands it the
        // new location, its didUpdateWidget sees the stored location changed
        // and fetches and re-schedules once. Doing the same fetch and
        // re-schedule here as well made every launch with a moved fix do both
        // jobs twice.
        if (mounted) setState(() {});
      }
    } catch (_) {}
  }

  Future<void> _applyWakeLockOnLaunch() async {
    final keepAwake = widget.storage.getBool(
      'keep_screen_awake',
      defaultValue: false,
    );
    if (keepAwake) {
      try {
        const platform = MethodChannel('com.quran.aya/system');
        await platform.invokeMethod('setKeepScreenOn', {'enabled': true});
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAlarmPermissionChange();
      _loadLastBookmark();
      // A time zone change, a DST switch or an alarm the system dropped is
      // repaired the next time the app comes to the foreground. Ten minutes
      // keeps a quick app switch from rebuilding the whole schedule.
      final last = _lastReschedule;
      if (last == null || DateTime.now().difference(last).inMinutes >= 10) {
        _lastReschedule = DateTime.now();
        unawaited(_rescheduleAllAlarms());
      }
    }
  }

  Future<void> _checkAlarmPermissionChange() async {
    final wasJustGranted = widget.storage.getBool(
      'alarm_permission_just_granted',
      defaultValue: false,
    );
    if (wasJustGranted) {
      await widget.storage.setBool('alarm_permission_just_granted', false);
      await _rescheduleAllAlarms();
    }
  }

  DateTime? _lastReschedule;

  /// Rebuilds the adhan schedule from the offline calculator, so it works with
  /// no network. BootReceiver drops the stale alarms on a time zone or clock
  /// change and asks the user to open the app; this is the other half of that.
  Future<void> _rescheduleAllAlarms() async {
    try {
      final loc = widget.storage.getLocation();
      final method = widget.storage.getInt('calc_method', defaultValue: 0);
      final school = widget.storage.getInt('asr_method', defaultValue: 0);

      final PrayerTimeData data = await OfflinePrayerService.getPrayerTimes(
        latitude: loc['latitude'] ?? 30.0444,
        longitude: loc['longitude'] ?? 31.2357,
        method: method,
        school: school,
        customFajr: widget.storage.getDouble(
          'custom_fajr_angle',
          defaultValue: 18.0,
        ),
        customIsha: widget.storage.getDouble(
          'custom_isha_angle',
          defaultValue: 17.0,
        ),
      );
      await NotificationService().schedulePrayerAlarms(data, widget.storage);
    } catch (e) {
      debugPrint('main_scaffold: adhan reschedule failed: $e');
    }
  }

  Future<void> _loadLastBookmark() async {
    // DashboardScreen fetches it directly
  }

  void _openAzkar(int tab) {
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AzkarScreen(
          storage: widget.storage,
          initialTabIndex: tab,
        ),
      ),
    );
  }

  void _navigateToSpecificVerse(int surahNum, int ayahNum) async {
    try {
      final surahs = await ApiService.fetchSurahList();
      final surah = surahs.firstWhere((s) => s.number == surahNum);
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SurahPagerScreen(
              initialSurah: surah,
              storage: widget.storage,
              initialAyahNumber: ayahNum,
            ),
          ),
        );
        await _loadLastBookmark();
      }
    } catch (_) {}
  }

  void _navigateToBookmark() async {
    final bookmarks = await widget.storage.getBookmarks();
    if (bookmarks.isEmpty) return;

    final lastBookmark = bookmarks.first;
    final surahNum = lastBookmark['surahNumber'] as int;
    final ayahNum = lastBookmark['ayahNumber'] as int;

    try {
      final surahs = await ApiService.fetchSurahList();
      final surah = surahs.firstWhere((s) => s.number == surahNum);

      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SurahPagerScreen(
              initialSurah: surah,
              storage: widget.storage,
              initialAyahNumber: ayahNum,
            ),
          ),
        );
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'فشل تحميل الإشارة المرجعية: $e',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomNavbarStyle = widget.storage.getString(
      'bottom_navbar_style',
      defaultValue: 'floating',
    );

    final List<Widget> screens = [
      DashboardScreen(
        storage: widget.storage,
        onTabChange: (index, {subTab}) {
          setState(() {
            _currentTab = index;
            if (index == 1 && subTab != null) {
              _prayerInitialTab = subTab;
            }
          });
        },
        onContinueReading: _navigateToBookmark,
      ),
      PrayerTimesScreen(
        storage: widget.storage,
        initialSubTab: _prayerInitialTab,
      ),
      TasbihScreen(storage: widget.storage),
      MoreScreen(
        storage: widget.storage,
        onThemeChanged: widget.onThemeChanged,
        onOpenPrayerTab: (subTab) {
          setState(() {
            _prayerInitialTab = subTab;
            _currentTab = 1;
          });
        },
      ),
    ];

    // Whichever tab is about to be shown is built now and stays mounted. This
    // covers every path that changes the tab: the nav bar, onTabChange, the
    // notification stream, the back handler and the bookmarks result.
    _builtTabs.add(_currentTab);
    final List<Widget> tabBodies = <Widget>[
      for (int i = 0; i < screens.length; i++)
        _builtTabs.contains(i) ? screens[i] : const SizedBox.shrink(),
    ];

    final List<String> tabTitles = [
      'الندى',
      'الصلاة',
      "المسبحة",
      "المزيد",
    ];

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        if (_currentTab != 0) {
          setState(() {
            _currentTab = 0;
          });
          return;
        }
        final now = DateTime.now();
        if (_lastPressedAt == null ||
            now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
          _lastPressedAt = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "اضغط مرتين للخروج من التطبيق",
              ),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        await SystemNavigator.pop();
      },
      child: Scaffold(
        extendBody: false,
        // The home, the tasbih and the more tab draw their own headers; the
        // prayer tab keeps a plain one because it has none of its own.
        appBar: _currentTab == 1
            ? AppBar(
                title: Text(tabTitles[1]),
                backgroundColor: Colors.transparent,
                elevation: 0,
                centerTitle: true,
              )
            : null,
        body: ValueListenableBuilder<AudioPlayState>(
          valueListenable: AudioManager.instance.playState,
          builder: (context, audioState, child) {
            return Stack(
              children: [
                // Every tab body starts below the status bar. The tabs that
                // draw their own title (home, tasbih, more) put it at the top
                // of their own column, so without this the title was drawn
                // inside the status bar zone and the system icons sat on it.
                // The prayer tab has an AppBar, which consumes the padding
                // itself, so this adds nothing there.
                SafeArea(
                  top: true,
                  bottom: false,
                  child: IndexedStack(index: _currentTab, children: tabBodies),
                ),
                if (_currentTab == 1)
                  AudioPlayerOverlay(
                    bottomPosition: bottomNavbarStyle == 'floating'
                        ? 16.0 + MediaQuery.of(context).padding.bottom
                        : kBottomNavigationBarHeight +
                              MediaQuery.of(context).padding.bottom +
                              8.0,
                    theme: theme,
                  ),
              ],
            );
          },
        ),
        bottomNavigationBar: AyaBottomNav(
          currentIndex: _currentTab,
          onTap: (index) {
            setState(() {
              _currentTab = index;
            });
          },
          items: [
            AyaNavItem(
              icon: Icons.dashboard_outlined,
              activeIcon: Icons.dashboard,
              label: 'الرئيسية',
            ),
            AyaNavItem(
              icon: Icons.access_time,
              activeIcon: Icons.access_time_filled,
              label: 'الصلاة',
            ),
            AyaNavItem(
              icon: Icons.blur_on,
              activeIcon: Icons.blur_on,
              label: 'المسبحة',
            ),
            AyaNavItem(
              icon: Icons.grid_view,
              activeIcon: Icons.grid_view,
              label: 'المزيد',
            ),
          ],
        ),
      ),
    );
  }
}
