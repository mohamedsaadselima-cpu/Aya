package com.quran.aya

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

class PreAdhanBroadcastReceiver : BroadcastReceiver() {

    /// The player for this alert's tone. The tone is the app's own now, on the
    /// alarm stream, so it can be given a level and stopped when it ends.
    private var tonePlayer: android.media.MediaPlayer? = null

    private fun finishTone(context: Context) {
        try {
            tonePlayer?.release()
        } catch (_: Exception) {}
        tonePlayer = null
        AlarmVolume.abandonFocus(context)
        AlarmVolume.restore(context)
    }


    override fun onReceive(context: Context, intent: Intent) {
        val alarmId = intent.getIntExtra("ALARM_ID", 0)
        val rawPrayerName = intent.getStringExtra("PRAYER_NAME") ?: "Prayer"
        val minutesBefore = intent.getIntExtra("MINUTES_BEFORE", 10)
        val alertMode = intent.getStringExtra("ALERT_MODE") ?: "vibrate"
        val scheduledTimestamp = intent.getLongExtra("SCHEDULED_TIMESTAMP", 0L)

        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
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

        val isJumuah = rawPrayerName.contains("الجمعة") || rawPrayerName.contains("jumu", ignoreCase = true)
        val isWarning = rawPrayerName.startsWith("⚠️")
        val isEarly = rawPrayerName.startsWith("⏰") || rawPrayerName.contains("مبكر", ignoreCase = true) || rawPrayerName.contains("early", ignoreCase = true)
        val isIqamah = (!isJumuah && !isWarning && !isEarly) && (rawPrayerName.startsWith("🕌") || minutesBefore < 0 || rawPrayerName.contains("إقامة") || rawPrayerName.contains("iqamah", ignoreCase = true))

        val pKey = when {
            rawPrayerName.contains("fajr", ignoreCase = true) || rawPrayerName.contains("فجر") -> "fajr"
            rawPrayerName.contains("dhuhr", ignoreCase = true) || rawPrayerName.contains("ظهر") -> "dhuhr"
            rawPrayerName.contains("asr", ignoreCase = true) || rawPrayerName.contains("عصر") -> "asr"
            rawPrayerName.contains("maghrib", ignoreCase = true) || rawPrayerName.contains("مغرب") -> "maghrib"
            rawPrayerName.contains("isha", ignoreCase = true) || rawPrayerName.contains("عشاء") -> "isha"
            else -> rawPrayerName.lowercase().trim()
        }

        val prayerName = when (pKey) {
            "fajr" -> if (isAr) "الفجر" else "Fajr"
            "dhuhr" -> if (isAr) "الظهر" else "Dhuhr"
            "asr" -> if (isAr) "العصر" else "Asr"
            "maghrib" -> if (isAr) "المغرب" else "Maghrib"
            "isha" -> if (isAr) "العشاء" else "Isha"
            else -> rawPrayerName
        }

        val effectiveAlertMode = if (isWarning || isEarly || isIqamah || isJumuah) {
            alertMode
        } else {
            prefs.getString("flutter.pre_adhan_${pKey}_mode", null)
                ?: prefs.getString("flutter.pre_adhan_alert_mode", alertMode)
                ?: alertMode
        }

        if (effectiveAlertMode == "off") return

        val isSound = effectiveAlertMode == "sound" || effectiveAlertMode == "real_reciter"
        val soundTone = prefs.getString("flutter.notification_sound_tone", "cut1") ?: "cut1"
        val soundRawName = when (soundTone) {
            "cut1" -> "pre_adhan_cut1"
            "call" -> "prayer_reminder_call"
            "takbeer" -> "adhan_meshary_al_fasy_kuwait"
            "salati" -> "pre_adhan_ela_salati"
            "system" -> null
            else -> "pre_adhan_cut1"
        }
        // The tone is played by the app itself now, on the alarm stream, the
        // same way the adhan is. So the channel carries the notice only and
        // makes no sound: a channel's sound cannot be given a level, cannot be
        // observed finishing and is muted by silent mode and by Do Not Disturb
        // even when the alarm stream is up, which is why the alert used to come
        // out quiet. The ids are new because Android never changes the sound of
        // an existing channel.
        val channelId = if (!isSound) {
            "pre_adhan_silent_channel_v3"
        } else {
            when (soundTone) {
                "cut1", "call", "takbeer", "salati" -> "pre_adhan_tone_${soundTone}_v2"
                else -> "pre_adhan_tone_chime_v3"
            }
        }
        val notifManager = NotificationManagerCompat.from(context)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                if (isSound) "Pre-Adhan Sound Alerts" else "Pre-Adhan Silent Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Reminders before prayer time"
                setSound(null, null)
                enableVibration(effectiveAlertMode != "silent")
            }
            notifManager.createNotificationChannel(channel)
        }

        val tapIntent = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP) }
        val tapPending = if (tapIntent != null) PendingIntent.getActivity(
            context, alarmId + 20000, tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        ) else null

        val iconRes = context.resources.getIdentifier(
            "ic_notification", "drawable", context.packageName
        )

        // The body has to describe the moment the reminder is shown, not the
        // moment it was scheduled. An alarm the system delayed (an inexact alarm
        // held by Doze) used to announce "15 minutes left" at the adhan itself.
        val lateByMinutes = if (scheduledTimestamp > 0L) {
            ((System.currentTimeMillis() - scheduledTimestamp) / 60000L).toInt()
                .coerceAtLeast(0)
        } else {
            0
        }
        val remainingMinutes = if (minutesBefore >= 0) {
            minutesBefore - lateByMinutes
        } else {
            minutesBefore
        }
        val absMinutes = kotlin.math.abs(remainingMinutes)
        val minutesStr = if (!isAr) {
            "$absMinutes minute${if (absMinutes == 1) "" else "s"}"
        } else {
            when (absMinutes) {
                1 -> "دقيقة واحدة"
                2 -> "دقيقتين"
                in 3..10 -> "$absMinutes دقائق"
                else -> "$absMinutes دقيقة"
            }
        }

        val (title, body) = when {
            isWarning -> {
                val t = if (isAr) "⚠️ تنبيه قرب انتهاء الوقت" else "⚠️ Prayer Time Ending Soon"
                val cleanMsg = rawPrayerName.removePrefix("⚠️").trim()
                val b = if (cleanMsg.isNotEmpty() && cleanMsg != "Prayer") cleanMsg else {
                    if (isAr) "سارع بأداء صلاة $prayerName قبل خروج وقتها" else "Hurry to pray $prayerName before its time ends"
                }
                Pair(t, b)
            }
            isJumuah -> {
                val t = if (isAr) "🕌 صلاة الجمعة" else "🕌 Jumu'ah Prayer"
                val b = if (remainingMinutes > 0) {
                    if (isAr) "بقي $minutesStr على صلاة الجمعة، تهيأ للذهاب إلى المسجد"
                    else "$minutesStr remaining until Jumu'ah prayer"
                } else if (isAr) {
                    "حان الآن موعد صلاة الجمعة (تأخر التنبيه)"
                } else {
                    "It is now time for Jumu'ah prayer (the reminder was late)"
                }
                Pair(t, b)
            }
            isEarly -> {
                val t = if (isAr) "⏰ تنبيه مبكر للصلاة" else "⏰ Early Prayer Reminder"
                val b = if (remainingMinutes > 0) {
                    if (isAr) "بقي $minutesStr على أذان صلاة $prayerName"
                    else "$minutesStr remaining until $prayerName Adhan"
                } else if (isAr) {
                    "حان الآن موعد أذان صلاة $prayerName (تأخر التنبيه)"
                } else {
                    "It is now time for $prayerName Adhan (the reminder was late)"
                }
                Pair(t, b)
            }
            isIqamah -> {
                val t = if (isAr) "🕌 إقامة الصلاة" else "🕌 Iqamah Reminder"
                val b = if (isAr) "حان الآن موعد إقامة صلاة $prayerName" else "It is now time for $prayerName prayer Iqamah"
                Pair(t, b)
            }
            else -> {
                val t = if (remainingMinutes > 0) {
                    if (isAr) "اقترب موعد الأذان" else "Adhan is approaching"
                } else if (isAr) {
                    "حان الآن موعد أذان $prayerName"
                } else {
                    "It is now time for $prayerName Adhan"
                }
                val b = if (remainingMinutes > 0) {
                    if (isAr) "بقي $minutesStr على أذان $prayerName"
                    else "$minutesStr remaining until $prayerName Adhan"
                } else if (isAr) {
                    "تأخر التنبيه عن وقته"
                } else {
                    "This reminder arrived late"
                }
                Pair(t, b)
            }
        }

        val notifBuilder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(if (iconRes != 0) iconRes else android.R.drawable.ic_popup_reminder)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(tapPending)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            // The same accent as the adhan itself: the pre-adhan alert used to
            // arrive with no colour at all, which read as a system notice.
            .setColor(ayaNotificationAccent(context))
            .setShowWhen(true)
            .setWhen(System.currentTimeMillis())
            .extend(NotificationCompat.WearableExtender())

        if (!isSound) {
            notifBuilder.setSound(null)
        }

        if (isSound) {
            // The tone is played here, on the alarm stream, exactly as the adhan
            // is: same usage, same stream, same raise and focus, and the level
            // goes back when the tone actually finishes rather than after a
            // guessed window. If the process dies mid-tone the level is not
            // lost: AlarmVolume writes it down before raising it, and the next
            // adhan, alert or boot restores it before playing anything.
            AlarmVolume.restoreLeftover(context)
            AlarmVolume.raise(context)
            AlarmVolume.requestFocus(context)
            val toneResId = soundRawName?.let {
                context.resources.getIdentifier(it, "raw", context.packageName)
            } ?: 0
            if (toneResId == 0) {
                AlarmVolume.abandonFocus(context)
                AlarmVolume.restore(context)
            } else {
                try {
                    tonePlayer = android.media.MediaPlayer().apply {
                        setAudioAttributes(
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ALARM)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .setLegacyStreamType(AudioManager.STREAM_ALARM)
                                .build()
                        )
                        val afd = context.resources.openRawResourceFd(toneResId)
                        if (afd != null) {
                            setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                            afd.close()
                        }
                        setOnPreparedListener { it.start() }
                        setOnCompletionListener { finishTone(context) }
                        setOnErrorListener { _, _, _ -> finishTone(context); true }
                        prepareAsync()
                    }
                } catch (e: Exception) {
                    android.util.Log.e("PreAdhan", "Tone failed: ${e.message}", e)
                    finishTone(context)
                }
            }
        }
        notifManager.notify(alarmId, notifBuilder.build())

        // The tone above now plays on every version, so the old Android 7 and
        // older path that played it a second time is gone.

        if (effectiveAlertMode != "silent") {
            try {
                val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (vibrator.hasVibrator()) {
                    val pattern = longArrayOf(0, 500, 200, 500, 200, 200)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vibrator.vibrate(
                            VibrationEffect.createWaveform(pattern, -1),
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ALARM)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build()
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        vibrator.vibrate(pattern, -1)
                    }
                }
            } catch (_: Exception) {}
        }
    }
}
