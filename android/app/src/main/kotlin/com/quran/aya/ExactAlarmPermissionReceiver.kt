package com.quran.aya

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import androidx.core.app.NotificationCompat

class ExactAlarmPermissionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (intent.action == AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED) {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                val prefs = context.getSharedPreferences(
                    "FlutterSharedPreferences", Context.MODE_PRIVATE
                )
                if (alarmManager.canScheduleExactAlarms()) {
                    prefs.edit().putBoolean("flutter.alarm_permission_just_granted", true).apply()
                    BootReceiver.rescheduleAlarms(context)
                    WidgetUtils.updateAllWidgets(context)
                } else {
                    // Revoking "Alarms & reminders" cancels every exact alarm the
                    // app holds, so the schedule is empty until something re-arms
                    // it. rescheduleAlarms already falls back to inexact alarms on
                    // the SecurityException, so this keeps the adhan late instead
                    // of absent, and the user is told why it is late.
                    BootReceiver.rescheduleAlarms(context)
                    WidgetUtils.updateAllWidgets(context)
                    notifyExactAlarmsLost(context, prefs)
                }
            }
        }
    }

    private fun notifyExactAlarmsLost(context: Context, prefs: SharedPreferences) {
        val notifLang = prefs.getString("flutter.notification_lang", "follow_app") ?: "follow_app"
        val isAr = when (notifLang) {
            "ar" -> true
            "en" -> false
            else -> if (prefs.contains("flutter.lang_code")) {
                prefs.getString("flutter.lang_code", "ar") == "ar"
            } else {
                prefs.getBoolean("flutter.widget_is_arabic", true)
            }
        }
        val channelId = "exact_alarm_warning"
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    channelId,
                    if (isAr) "دقة مواعيد الأذان" else "Adhan timing",
                    NotificationManager.IMPORTANCE_HIGH
                )
            )
        }
        val tap = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP) }
        val tapPending = tap?.let {
            PendingIntent.getActivity(
                context, 91001, it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
        val icon = context.resources.getIdentifier(
            "ic_notification", "drawable", context.packageName
        )
        val notif = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(if (icon != 0) icon else android.R.drawable.ic_popup_reminder)
            .setContentTitle(if (isAr) "الأذان هيتأخر شوية" else "The adhan may be late")
            .setContentText(
                if (isAr) "اسمح للتطبيق بالمنبهات الدقيقة من إعدادات الأندرويد"
                else "Allow Alarms & reminders for Aya in Android Settings"
            )
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(tapPending)
            .build()
        manager.notify(91002, notif)
    }
}
