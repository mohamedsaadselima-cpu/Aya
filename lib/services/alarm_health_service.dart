import '../core/adhan_native_controller.dart';

class AlarmHealthService {
  static Future<Map<String, dynamic>> checkHealth() async {
    final alarms = await AdhanNativeController.instance.getScheduledAlarms();
    final systemState = await AdhanNativeController.instance
        .getAlarmManagerState();

    int activeCount = 0;
    int activeMainCount = 0;
    int pastCount = 0;
    int earliestFutureMain = 0;

    for (final alarm in alarms) {
      final bool isPast = alarm['isPast'] as bool? ?? false;
      final bool isPreAdhan = alarm['isPreAdhan'] as bool? ?? false;
      if (isPast) {
        pastCount++;
        final int? id = alarm['id'] as int?;
        if (id != null) {
          await AdhanNativeController.instance.cancelAlarm(id: id);
        }
      } else {
        activeCount++;
        if (!isPreAdhan) {
          activeMainCount++;
          final int trigger = (alarm['trigger'] as num?)?.toInt() ?? 0;
          if (trigger > 0 && (earliestFutureMain == 0 || trigger < earliestFutureMain)) {
            earliestFutureMain = trigger;
          }
        }
      }
    }

    // The app's own record says an alarm exists. Android only proves it when
    // its next alarm clock for this app matches the earliest stored trigger,
    // so a schedule that was dropped in the background shows up here.
    final int systemNextAlarmClock =
        (systemState['nextAlarmClock'] as num?)?.toInt() ?? 0;
    final bool systemMatches = earliestFutureMain > 0 &&
        systemNextAlarmClock > 0 &&
        (systemNextAlarmClock - earliestFutureMain).abs() <= 1000;
    final bool canScheduleExact = systemState['canScheduleExact'] as bool? ?? true;

    return {
      'total': alarms.length,
      'active': activeCount,
      'activeMain': activeMainCount,
      'cleanedPast': pastCount,
      'systemNextAlarmClock': systemNextAlarmClock,
      'systemMatches': systemMatches,
      'canScheduleExact': canScheduleExact,
      'isHealthy': activeMainCount >= 5 && systemMatches,
    };
  }
}
