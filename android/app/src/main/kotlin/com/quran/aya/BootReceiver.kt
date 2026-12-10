package com.quran.aya

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.util.TimeZone

class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val validActions = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_LOCALE_CHANGED
        )

        if (intent.action !in validActions) return

        // Android keeps the alarm stream level across a reboot, so an adhan cut
        // off by a power cycle would leave the stream at the maximum the app
        // raised it to. That stream is the user's alarm clock and every other
        // app's alarms, so the saved level goes back before anything else runs.
        AlarmVolume.restoreLeftover(context)

        // A clock or time zone change moves every stored absolute trigger away
        // from the local prayer time it was computed for. A zone change, a DST
        // switch included, moves all of them by the same offset delta, so the
        // schedule is re-anchored here instead of being dropped: the adhan has
        // to keep working across the change without the user opening the app.
        if (intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            if (reanchorStoredAlarms(context)) {
                rescheduleAlarms(context)
                WidgetUtils.updateAllWidgets(context)
            } else {
                // The stored schedule cannot be re-anchored from here (no zone
                // offset was recorded when it was armed). Drop it and ask for
                // the app to be opened, which rebuilds it from the offline
                // calculator.
                cancelStoredAlarms(context)
                WidgetUtils.updateAllWidgets(context)
                notifyNeedsReschedule(context)
            }
            return
        }

        // A reboot, or a package update, can also cross a zone change (a device
        // that was off over a DST switch or while travelling), so re-anchor
        // before arming. The result is ignored here: the schedule is re-armed
        // from whatever is stored either way.
        reanchorStoredAlarms(context)
        rescheduleAlarms(context)
        WidgetUtils.updateAllWidgets(context)
    }

    companion object {
        /// Zone offset in effect when the stored alarms were armed. The change
        /// between this and the current offset is how far every stored trigger
        /// has to move.
        const val KEY_UTC_OFFSET = "schedule_utc_offset"

        /// Moves every stored alarm by the change in zone offset and returns
        /// true when the stored triggers can be trusted afterwards.
        ///
        /// A DST switch or a time zone change leaves the local prayer times
        /// where they are and moves their absolute instants by the same amount,
        /// so shifting the stored triggers is the same answer the Dart
        /// calculator would produce, without recomputing anything here. A pure
        /// clock change leaves the delta at zero: the triggers are absolute
        /// instants and are already right, so nothing moves.
        ///
        /// Returns false only when the schedule was armed by a build that did
        /// not record an offset, which is the one case this cannot repair.
        fun reanchorStoredAlarms(context: Context): Boolean {
            val prefs = context.getSharedPreferences("adhan_alarms_native", Context.MODE_PRIVATE)
            if (!prefs.contains(KEY_UTC_OFFSET)) return false

            val triggerKeys = prefs.all.keys.filter { it.endsWith("_trigger") }
            val storedOffset = prefs.getLong(KEY_UTC_OFFSET, 0L)
            val currentOffset =
                TimeZone.getDefault().getOffset(System.currentTimeMillis()).toLong()
            val delta = currentOffset - storedOffset

            // One commit moves every trigger and records the offset it now
            // belongs to, so dying here cannot leave the schedule moved without
            // the offset that says so, or the other way round.
            prefs.edit().apply {
                if (delta != 0L) {
                    for (key in triggerKeys) {
                        putLong(key, prefs.getLong(key, 0L) + delta)
                    }
                }
                putLong(KEY_UTC_OFFSET, currentOffset)
                apply()
            }
            return true
        }

        /// Drops every alarm this app stored, so nothing rings at a time that
        /// no longer belongs to the user's local prayer times.
        fun cancelStoredAlarms(context: Context) {
            val prefs = context.getSharedPreferences("adhan_alarms_native", Context.MODE_PRIVATE)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val ids = prefs.all.keys
                .filter { it.endsWith("_trigger") }
                .mapNotNull { it.removePrefix("alarm_").removeSuffix("_trigger").toIntOrNull() }
                .distinct()
            for (id in ids) {
                for (cls in listOf(
                    AdhanBroadcastReceiver::class.java,
                    PreAdhanBroadcastReceiver::class.java
                )) {
                    val pendingIntent = PendingIntent.getBroadcast(
                        context,
                        id,
                        Intent(context, cls),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    alarmManager.cancel(pendingIntent)
                }
            }
            prefs.edit().clear().apply()
        }

        fun notifyNeedsReschedule(context: Context) {
            try {
                val flutterPrefs =
                    context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val isAr = flutterPrefs.getString("flutter.lang_code", "ar") != "en"
                val notifManager = NotificationManagerCompat.from(context)
                val channelId = "adhan_reschedule_v1"
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    notifManager.createNotificationChannel(
                        NotificationChannel(
                            channelId,
                            if (isAr) "مواعيد الأذان" else "Adhan schedule",
                            NotificationManager.IMPORTANCE_DEFAULT
                        ).apply {
                            description = "Asks for the app to be opened after a clock change"
                            setSound(null, null)
                            enableVibration(false)
                            setShowBadge(false)
                        }
                    )
                }
                val iconRes = context.resources.getIdentifier(
                    "ic_notification", "drawable", context.packageName
                )
                val notif = NotificationCompat.Builder(context, channelId)
                    .setSmallIcon(if (iconRes != 0) iconRes else android.R.drawable.ic_popup_reminder)
                    .setContentTitle(
                        if (isAr) "افتح الندى لتحديث مواعيد الأذان"
                        else "Open Al Nada to refresh adhan times"
                    )
                    .setContentText(
                        if (isAr) "تغيّر وقت الجهاز أو منطقته الزمنية، والمواعيد تحتاج إعادة حساب."
                        else "The device clock or time zone changed, so the times need to be rebuilt."
                    )
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setAutoCancel(true)
                    .build()
                notifManager.notify(3020, notif)
            } catch (e: Exception) {
                android.util.Log.e("BootReceiver", "Reschedule notice failed: ${e.message}", e)
            }
        }

        fun rescheduleAlarms(context: Context) {
            val prefs = context.getSharedPreferences("adhan_alarms_native", Context.MODE_PRIVATE)
            val allKeys = prefs.all.keys.filter { it.endsWith("_trigger") }
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

            for (key in allKeys) {
                val idStr = key.removePrefix("alarm_").removeSuffix("_trigger")
                val id = idStr.toIntOrNull() ?: continue

                val triggerAt = prefs.getLong(key, 0L)
                if (triggerAt <= System.currentTimeMillis()) continue // Skip past alarms

                val mp3ResName = prefs.getString("alarm_${id}_mp3", "") ?: ""
                val prayerName = prefs.getString("alarm_${id}_prayer", "Prayer") ?: "Prayer"
                val vibration = prefs.getBoolean("alarm_${id}_vibration", true)
                val isPreAdhan = prefs.getBoolean("alarm_${id}_is_pre_adhan", false)
                val minutesBefore = prefs.getInt("alarm_${id}_minutes_before", 10)
                val alertMode = prefs.getString("alarm_${id}_alert_mode", "vibrate") ?: "vibrate"

                val targetClass = if (isPreAdhan) PreAdhanBroadcastReceiver::class.java else AdhanBroadcastReceiver::class.java
                val alarmIntent = Intent(context, targetClass).apply {
                    if (isPreAdhan) {
                        putExtra("ALARM_ID", id)
                        putExtra("PRAYER_NAME", prayerName)
                        putExtra("MINUTES_BEFORE", minutesBefore)
                        putExtra("ALERT_MODE", alertMode)
                        putExtra("SCHEDULED_TIMESTAMP", triggerAt)
                    } else {
                        putExtra("ALARM_ID", id)
                        putExtra("MP3_RES_NAME", mp3ResName)
                        putExtra("PRAYER_NAME", prayerName)
                        putExtra("ENABLE_VIBRATION", vibration)
                        putExtra("SCHEDULED_TIMESTAMP", triggerAt)
                    }
                }

                val pendingIntent = PendingIntent.getBroadcast(
                    context, id, alarmIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )

                try {
                    if (!isPreAdhan && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                        val showIntent = PendingIntent.getActivity(
                            context,
                            id + 50000,
                            Intent(android.provider.AlarmClock.ACTION_SHOW_ALARMS).apply {
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            },
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                        )
                        val clockInfo = AlarmManager.AlarmClockInfo(triggerAt, showIntent)
                        alarmManager.setAlarmClock(clockInfo, pendingIntent)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
                    } else {
                        alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
                    }
                } catch (e: Exception) {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
                        }
                    } catch (_: Exception) {}
                }
            }
        }
    }
}
