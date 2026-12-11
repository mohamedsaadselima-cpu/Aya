package com.quran.aya

import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.BitmapFactory
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.support.v4.media.session.MediaSessionCompat
import android.support.v4.media.session.PlaybackStateCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.media.VolumeProviderCompat
import android.util.Log

/// The app's gold (Aya.gold in lib/theme/aya_design.dart). The notification
/// tints its small icon with it, the way every screen behind it is gold on
/// green.
// The accent follows the app's theme. The pale gold is the app's gold on the
// dark shade; on the cream theme it would sit near-invisible on a light shade,
// so the cream theme takes the deep gold the cream palette uses.
private fun adhanNotificationColor(context: Context): Int =
    ayaNotificationAccent(context)

class AdhanBroadcastReceiver : BroadcastReceiver(), SensorEventListener {

    /// The alarm this receiver instance is handling. The accelerometer callback
    /// has no access to the intent, and more than one adhan can be live.
    private var currentAlarmId: Int = 0

    /// The missed-prayer notification: shown when a held adhan has gone stale,
    /// and now also when the in-call retry window runs out.
    private fun missedPrayerNotification(
        context: Context,
        channelId: String,
        prayerName: String,
        isAr: Boolean
    ) = NotificationCompat.Builder(context, channelId)
        .setSmallIcon(
            context.resources.getIdentifier("ic_notification", "drawable", context.packageName)
                .let { if (it != 0) it else android.R.drawable.ic_popup_reminder }
        )
        .setContentTitle(if (isAr) "فاتتك صلاة $prayerName" else "You missed $prayerName")
        .setPriority(NotificationCompat.PRIORITY_HIGH)
        .setAutoCancel(true)
        .build()

    @SuppressLint("MissingPermission")
    override fun onReceive(context: Context, intent: Intent) {
        val alarmId = intent.getIntExtra("ALARM_ID", 0)
        val mp3ResName = intent.getStringExtra("MP3_RES_NAME") ?: ""
        val rawPrayerName = intent.getStringExtra("PRAYER_NAME") ?: "Prayer"
        val enableVibration = intent.getBooleanExtra("ENABLE_VIBRATION", true)
        val scheduledTimestamp = intent.getLongExtra("SCHEDULED_TIMESTAMP", 0L)
        val maxDurationMs = intent.getIntExtra("MAX_DURATION_MS", 0)
        val soundTest = intent.getBooleanExtra("SOUND_TEST", false)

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

        // ── Check live user preferences (strictly respect vibration/silent mode) ──
        val storedPrayerMode = prefs.getString("flutter.adhan_mode_$pKey", null)
            ?: prefs.getString("flutter.adhan_alert_mode", null)

        val isSoundWanted = when (storedPrayerMode) {
            "vibrate", "silent", "off" -> false
            else -> mp3ResName.isNotEmpty() &&
                mp3ResName != "none" &&
                mp3ResName != "silent" &&
                mp3ResName != "vibrate" &&
                mp3ResName != "off"
        }

        val isVibrationWanted = when (storedPrayerMode) {
            "silent", "off" -> false
            else -> enableVibration
        }

        val channelId = "adhan_alert_v5"
        val notifManager = NotificationManagerCompat.from(context)

        // Ensure notification channel exists before Missed Prayer check or main notification
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId, "Adhan Alert",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Adhan playback notification"
                setSound(null, null)
                enableVibration(false)
                setShowBadge(false)
            }
            notifManager.createNotificationChannel(channel)
        }

        val now = System.currentTimeMillis()
        val deferCount = intent.getIntExtra("ADHAN_DEFER_COUNT", 0)

        // ── Never ring while the phone is in a call ──────────────────────────
        // AudioManager.mode is the in-call signal that needs no permission on
        // Android 8 through 15: MODE_IN_CALL and MODE_IN_COMMUNICATION cover
        // cellular and VoIP calls, MODE_RINGTONE covers an incoming call that
        // has not been answered yet. TelephonyManager.callState would be more
        // precise but needs READ_PHONE_STATE, so it is not used.
        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val audioMode = audioManager.mode
        val inCall = audioMode == AudioManager.MODE_IN_CALL ||
            audioMode == AudioManager.MODE_IN_COMMUNICATION ||
            audioMode == AudioManager.MODE_RINGTONE

        if (inCall) {
            val heldIcon = context.resources.getIdentifier(
                "ic_notification", "drawable", context.packageName
            )
            val heldChannelId = "adhan_deferred_v1"
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val heldChannel = NotificationChannel(
                    heldChannelId,
                    if (isAr) "أذان مؤجل" else "Deferred Adhan",
                    NotificationManager.IMPORTANCE_DEFAULT
                ).apply {
                    description = "Adhan held back while a call was in progress"
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(true)
                }
                notifManager.createNotificationChannel(heldChannel)
            }

            val heldTapIntent = context.packageManager
                .getLaunchIntentForPackage(context.packageName)
                ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP) }
            val heldTapPending = if (heldTapIntent != null) PendingIntent.getActivity(
                context, alarmId + 10000, heldTapIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            ) else null

            val heldNotif = NotificationCompat.Builder(context, heldChannelId)
                .setSmallIcon(if (heldIcon != 0) heldIcon else android.R.drawable.ic_popup_reminder)
                .setContentTitle(
                    if (isAr) "حان الآن موعد أذان $prayerName"
                    else "It is now time for $prayerName Adhan"
                )
                .setContentText(
                    if (isAr) "الأذان هيرن بعد ما المكالمة تخلص"
                    else "The adhan will play when your call ends"
                )
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setAutoCancel(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(heldTapPending)
                .build()
            notifManager.notify(alarmId, heldNotif)

            // Re-check every 45s, up to forty tries: half an hour of call. The
            // old cap of six stopped the chain after four and a half minutes and
            // then returned without scheduling anything, so a longer call lost
            // the adhan with nothing shown at all. When the window does run out
            // the user gets the missed-prayer notification instead of silence.
            if (deferCount < 40) {
                val retryIntent = Intent(context, AdhanBroadcastReceiver::class.java).apply {
                    putExtras(intent)
                    putExtra("ADHAN_DEFER_COUNT", deferCount + 1)
                }
                val retryPending = PendingIntent.getBroadcast(
                    context, alarmId + 70000, retryIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
                val retryAt = System.currentTimeMillis() + 45_000L
                try {
                    alarmManager.setExactAndAllowWhileIdle(
                        android.app.AlarmManager.RTC_WAKEUP, retryAt, retryPending
                    )
                } catch (_: SecurityException) {
                    alarmManager.set(android.app.AlarmManager.RTC_WAKEUP, retryAt, retryPending)
                }
            } else {
                notifManager.notify(
                    alarmId + 8000,
                    missedPrayerNotification(context, channelId, prayerName, isAr)
                )
            }
            return
        }

        // ── Post-call path ───────────────────────────────────────────────────
        // An adhan that was held for a call only plays when the prayer time was
        // less than 7 minutes ago. Later than that the user gets the
        // missed-prayer notification instead of a late adhan. Outside a call
        // there is no cutoff: a late adhan still plays, it is never swallowed.
        if (deferCount > 0 && scheduledTimestamp > 0 &&
            now - scheduledTimestamp > 7 * 60 * 1000
        ) {
            notifManager.notify(
                alarmId + 8000,
                missedPrayerNotification(context, channelId, prayerName, isAr)
            )
            return
        }

        currentAlarmId = alarmId
        val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
            "Aya:AdhanWakeLock"
        )
        wakeLock.acquire(10 * 60 * 1000L)

        val tapIntent = context.packageManager
            .getLaunchIntentForPackage(context.packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP) }
        val tapPending = if (tapIntent != null) PendingIntent.getActivity(
            context, alarmId + 10000, tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        ) else null

        val iconRes = context.resources.getIdentifier(
            "ic_notification", "drawable", context.packageName
        )

        // The app's own icon and gold, the same pair the dhikr notification
        // carries, so a prayer notice and a dhikr notice read as one app.
        val largeIconRes = context.resources.getIdentifier(
            "ic_notification_large", "drawable", context.packageName
        )
        val largeIcon = if (largeIconRes != 0) {
            BitmapFactory.decodeResource(context.resources, largeIconRes)
        } else null

        val fullScreenIntent = Intent(context, AdhanLockscreenActivity::class.java).apply {
            putExtra("PRAYER_NAME", prayerName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val fullScreenPending = PendingIntent.getActivity(
            context, alarmId + 30000, fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notifTitle = if (isAr) "حان الآن موعد أذان $prayerName" else "It is now time for $prayerName Adhan"
        val notifText = if (isAr) "اضغط لفتح التطبيق" else "Tap to open Aya app"

        val notif = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(if (iconRes != 0) iconRes else android.R.drawable.ic_popup_reminder)
            .setContentTitle(notifTitle)
            .setContentText(notifText)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setFullScreenIntent(fullScreenPending, true)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(tapPending)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setColor(adhanNotificationColor(context))
            .setLargeIcon(largeIcon)
            .extend(NotificationCompat.WearableExtender())
            .build()

        notifManager.notify(alarmId, notif)

        // Hold the process in the foreground for the length of this adhan. The
        // audio still runs from this receiver; the service exists so Android
        // treats the process as foreground instead of a background receiver
        // that Doze, an OEM killer or the low-memory killer may take away
        // mid-recitation. Best effort: if it cannot start, the adhan plays as
        // it always did.
        if (isSoundWanted) {
            AdhanPlaybackService.start(
                context,
                alarmId,
                channelId,
                notifTitle,
                notifText,
                prayerName,
                maxDurationMs
            )
        }

        // The full-screen intent above is the supported way to raise the adhan
        // screen. startActivity from a background receiver has been blocked
        // since Android 10; when the system refuses the full-screen intent the
        // notification still shows as a heads-up alert and the adhan plays.

        // ── Vibration ─────────────────────
        if (isVibrationWanted) {
            try {
                val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (vibrator.hasVibrator()) {
                    val isFajr = pKey == "fajr"
                    val pattern = if (isFajr)
                        longArrayOf(0, 1000, 300, 1000, 300, 1000, 300, 500, 200, 500)
                    else
                        longArrayOf(0, 1000, 500, 1000, 500, 500)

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

        // ── Update Widgets immediately so countdown switches to next prayer ─────
        WidgetUtils.updateAllWidgets(context)

        var sensorManager: SensorManager? = null
        var postActionsDone = false

        fun triggerPostAdhanActions() {
            if (postActionsDone) return
            postActionsDone = true
            // 1. Silent Post-Adhan Dua Notification (Purely silent, LOW importance, does NOT grab audio focus)
            val duaEnabled = prefs.getBoolean("flutter.post_adhan_dua", true)
            if (duaEnabled) {
                val duaChannelId = "dua_silent_channel_v2"
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val duaChannel = NotificationChannel(
                        duaChannelId, "Dua Notification",
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        setSound(null, null)
                        enableVibration(false)
                        setShowBadge(false)
                    }
                    notifManager.createNotificationChannel(duaChannel)
                }

                val duaTitle = if (isAr) "دعاء بعد الأذان" else "Dua After Adhan"
                val duaText = if (isAr)
                    "اللهم رب هذه الدعوة التامة والصلاة القائمة آت محمداً الوسيلة والفضيلة وابعثه مقاماً محموداً الذي وعدته، رضيت بالله رباً وبالإسلام ديناً وبمحمد صلى الله عليه وسلم نبياً ورسولاً."
                else
                    "O Allah, Lord of this perfect call and established prayer, grant Muhammad the intercession and favor, and raise him to the praised station You promised him."

                val duaNotif = NotificationCompat.Builder(context, duaChannelId)
                    .setSmallIcon(if (iconRes != 0) iconRes else android.R.drawable.ic_popup_reminder)
                    .setContentTitle(duaTitle)
                    .setContentText(duaText)
                    .setStyle(NotificationCompat.BigTextStyle().bigText(duaText))
                    .setPriority(NotificationCompat.PRIORITY_LOW)
                    .setSound(null)
                    .setVibrate(null)
                    .setAutoCancel(true)
                    .setTimeoutAfter(120_000)
                    .build()
                notifManager.notify(alarmId + 9000, duaNotif)
            }

            // 2. Auto-DND Trigger
            val dndEnabled = prefs.getBoolean("flutter.auto_dnd_enabled", false)
            if (dndEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                // Flutter stores these as Long, so a plain getInt throws
                // ClassCastException. getSafeInt reads Long, Int or String.
                val dndMinutes = if (prefs.contains("flutter.auto_dnd_duration")) {
                    WidgetUtils.getSafeInt(prefs, "auto_dnd_duration", 20)
                } else {
                    WidgetUtils.getSafeInt(prefs, "auto_dnd_minutes", 20)
                }
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (nm.isNotificationPolicyAccessGranted) {
                    val currentFilter = nm.currentInterruptionFilter
                    if (currentFilter != NotificationManager.INTERRUPTION_FILTER_PRIORITY) {
                        prefs.edit().putInt("flutter.prev_interruption_filter", currentFilter).apply()
                        nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
                    }

                    val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
                    val restoreIntent = Intent(context, DndRestoreReceiver::class.java)
                    val restorePending = PendingIntent.getBroadcast(
                        context, 6000, restoreIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    alarmManager.setExactAndAllowWhileIdle(
                        android.app.AlarmManager.RTC_WAKEUP,
                        System.currentTimeMillis() + dndMinutes * 60_000L,
                        restorePending
                    )
                }
            }

            // Update Widgets after prayer trigger
            WidgetUtils.updateAllWidgets(context)
        }

        // If vibration only / silent / no sound requested, skip MediaPlayer completely!
        if (!isSoundWanted) {
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                if (wakeLock.isHeld) wakeLock.release()
                triggerPostAdhanActions()
            }, 5000L)
            return
        }

        // ── Accelerometer (flip-face-down stop, gated by athan_stop_gesture) ──
        val stopGesture = prefs.getString("flutter.athan_stop_gesture", "both") ?: "both"
        val allowFlipStop = stopGesture == "both" || stopGesture == "flip_only"
        val allowVolumeStop = stopGesture == "both" || stopGesture == "volume_only"

        Companion.alarmStartTime = System.currentTimeMillis()
        Companion.lastZ = 0f
        if (allowFlipStop) {
            try {
                val sm = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
                sensorManager = sm
                val accelerometer = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                sm.registerListener(this, accelerometer, SensorManager.SENSOR_DELAY_NORMAL)
            } catch (_: Exception) {}
        }

        // ── MediaPlayer Reciter Selection ─────────────────────────────
        // Match Fajr-specific resource names before general substrings (e.g., "meshary").
        // The settings screen's test carries SOUND_TEST: it is there to play the
        // reciter the user just picked, so it keeps that file even when this
        // prayer's own mode is "beep", which would otherwise swap in the short
        // reminder voice and make the test sound like a different, quieter
        // thing than the adhan it is testing.
        val mappedResName = if (storedPrayerMode == "beep" && !soundTest) {
            "prayer_reminder_call"
        } else {
            when {
                mp3ResName.contains("fajr_meshary") -> "adhan_fajr_meshary_al_fasy_kuwait"
                mp3ResName.contains("fajr_abdelbasset") -> "adhan_fajr_abdelbasset_abdessamad_egypte"
                mp3ResName.contains("fajr_manssour") -> "adhan_fajr_manssour_el_zahrani"
                mp3ResName.contains("fajr_al_haram") || mp3ResName == "madinah" -> "adhan_fajr_al_haram_el_madani_saoudia"
                mp3ResName.contains("haddiwi") || mp3ResName == "nurdin" -> "adhan_fajr_nurdin_al_haddiwi_fajr_morocco"
                mp3ResName.contains("meshary") || mp3ResName == "mishary" -> "adhan_meshary_al_fasy_kuwait"
                mp3ResName.contains("abdelbasset") || mp3ResName == "abdul_basit" -> "adhan_abdelbasset_abdessamad_egypte"
                mp3ResName.contains("zahrani") || mp3ResName == "manssour" -> "adhan_manssour_el_zahrani"
                mp3ResName.contains("quds") || mp3ResName == "maghriby" -> "adhan_nurdin_hamza_al_maghriby_quds"
                mp3ResName.contains("kazabri") -> "adhan_omar_al_kazabri_morocco"
                mp3ResName.contains("riad") -> "adhan_riad_al_djazairi_algeria"
                mp3ResName.contains("nakshabandi") -> "adhan_sayed_al_nakshabandi_egypte"
                else -> mp3ResName.replace(".mp3", "")
            }
        }

        // A silent adhan: the reader switched the sound off, or this prayer's
        // mode is silent. Nothing is played; the notification still names the
        // prayer and the adhan screen still comes up. Before this, the empty
        // name fell through the lookup, returned zero, and fell back to the
        // default reciter, so "silent" played Mishary.
        val isSilent = mp3ResName.isBlank()

        var resId = if (isSilent) {
            0
        } else {
            context.resources.getIdentifier(mappedResName, "raw", context.packageName)
        }
        if (resId == 0 && !isSilent) {
            resId = context.resources.getIdentifier("adhan_meshary_al_fasy_kuwait", "raw", context.packageName)
        }

        if (resId == 0 && !isSilent) {
            if (wakeLock.isHeld) wakeLock.release()
            triggerPostAdhanActions()
            return
        }

        var player: MediaPlayer? = null
        var mediaSession: MediaSessionCompat? = null
        var isStopped = false

        fun stop() {
            if (isStopped) return
            isStopped = true
            Companion.unregisterStop(alarmId)

            try {
                sensorManager?.unregisterListener(this)
            } catch (_: Exception) {}

            try {
                if (player != null && player!!.isPlaying) {
                    player!!.stop()
                }
                player?.release()
                player = null
            } catch (_: Exception) {}

            try {
                mediaSession?.isActive = false
                mediaSession?.release()
                mediaSession = null
            } catch (_: Exception) {}

            notifManager.cancel(alarmId)
            AdhanPlaybackService.stop(context)
            AlarmVolume.abandonFocus(context)
            AlarmVolume.restore(context)
            if (wakeLock.isHeld) wakeLock.release()
            triggerPostAdhanActions()
        }

        // ── MediaSessionCompat for volume-key stop ──────────────────
        if (allowVolumeStop) {
            mediaSession = MediaSessionCompat(context, "AyaAdhan")
            mediaSession?.setPlaybackState(
                PlaybackStateCompat.Builder()
                    .setState(PlaybackStateCompat.STATE_PLAYING, 0, 0f)
                    .build()
            )
            val volumeProvider = object : VolumeProviderCompat(
                // Reported at full, not at half. A session set to remote volume
                // control reports its own level, and while the app is in the
                // foreground that reported level is what the framework applies
                // to the output: at 50 the adhan played 6 dB down in the test
                // and at full at prayer time, with the alarm slider at maximum
                // the whole time. The provider is relative, so the volume keys
                // still arrive at onAdjustVolume and still stop the adhan.
                VolumeProviderCompat.VOLUME_CONTROL_RELATIVE, 100, 100
            ) {
                override fun onAdjustVolume(direction: Int) {
                    stop()
                }
            }
            mediaSession?.setPlaybackToRemote(volumeProvider)
            mediaSession?.isActive = true
        }


        // ── Takbeer-only / Beep max duration handling ────────────────────
        val effectiveMaxDurationMs = when {
            maxDurationMs > 0 -> maxDurationMs
            // The test plays the whole reciter, so the short-mode caps do not
            // apply to it: cutting the adhan at eight seconds was the second
            // half of why the test did not sound like the adhan.
            storedPrayerMode == "takbeer_only" && !soundTest -> 15_000
            storedPrayerMode == "beep" && !soundTest -> 8_000
            else -> 0
        }
        if (effectiveMaxDurationMs > 0) {
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                stop()
            }, effectiveMaxDurationMs.toLong())
        }

        // ── Alarm stream ────────────────────────────────────────────
        // The adhan plays on the alarm stream, so its level is the phone's
        // alarm volume, not the app's. Lift that stream to its maximum for the
        // length of the adhan and put it back in stop(); the level it had is
        // written down first, so a killed process cannot leave it at maximum.
        if (!isSilent) {
            AlarmVolume.restoreLeftover(context)
            AlarmVolume.raise(context)
            AlarmVolume.requestFocus(context)
        }

        // ── MediaPlayer ─────────────────────────────────────────────
        // prepareAsync, never prepare: a synchronous prepare inside onReceive
        // blocks the broadcast thread and is the classic ANR shape on a loaded
        // device. Playback starts from the prepared callback.
        if (!isSilent) try {
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .setLegacyStreamType(AudioManager.STREAM_ALARM)
                        .build()
                )
                val afd = context.resources.openRawResourceFd(resId)
                if (afd != null) {
                    setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                }
                setOnPreparedListener { prepared ->
                    try {
                        // Full volume from the first frame. There used to be a
                        // ramp here that started at a fifth of the stream and
                        // climbed for five seconds; it made the adhan sound
                        // quiet, and the alarm stream's own level is the only
                        // thing that should decide how loud it is.
                        prepared.start()
                    } catch (e: Exception) {
                        Log.e("AdhanBroadcastReceiver", "Error starting adhan: ${e.message}", e)
                        stop()
                    }
                }
                setOnCompletionListener { stop() }
                setOnErrorListener { _, _, _ ->
                    stop()
                    true
                }
                prepareAsync()
            }
            player = mp
        } catch (e: Exception) {
            Log.e("AdhanBroadcastReceiver", "Error creating MediaPlayer: ${e.message}", e)
            if (wakeLock.isHeld) wakeLock.release()
            return
        }

        Companion.registerStop(alarmId, ::stop)
        Companion.armScreenOffStop(context)

        if (isSilent) {
            // Nothing is playing, so nothing ends the adhan by finishing. Hold
            // it open for the length of a short adhan and then stop, so the
            // screen and the notification behave as they do with sound and the
            // post-adhan dua is not posted the moment the adhan begins.
            android.os.Handler(android.os.Looper.getMainLooper())
                .postDelayed({ stop() }, SILENT_ADHAN_MS)
        }
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        // Ignore events in the first 2.5 seconds to prevent accidental stop from resting position
        if (System.currentTimeMillis() - Companion.alarmStartTime < 2500L) {
            Companion.lastZ = event.values[2]
            return
        }
        if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            val z = event.values[2]
            // Require transition from upright/face-up (lastZ >= 0) to face-down (z < -8.5f)
            if (z < -8.5f && Companion.lastZ >= 0f) {
                Companion.stopById(currentAlarmId)
            }
            Companion.lastZ = z
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    companion object {
        /// One stop handle per running adhan. A single static slot meant a
        /// second adhan overwrote the first, and the first then played on with
        /// nothing able to stop it.
        private val activeStops = java.util.concurrent.ConcurrentHashMap<Int, () -> Unit>()

        var lastZ: Float = 0f
        var alarmStartTime: Long = 0L

        /// How long a silent adhan stays up. Long enough to read the screen and
        /// press its button, short enough that the post-adhan dua still arrives
        /// after the adhan rather than an hour later.
        private const val SILENT_ADHAN_MS = 3 * 60 * 1000L

        fun registerStop(id: Int, stop: () -> Unit) {
            activeStops[id] = stop
        }

        fun unregisterStop(id: Int) {
            activeStops.remove(id)
            if (activeStops.isEmpty()) disarmScreenOffStop()
        }

        /// True while any adhan is playing.
        fun isPlaying(): Boolean = activeStops.isNotEmpty()

        /// Armed while an adhan is playing. A display that goes off while the
        /// adhan screen is up means the side button was pressed, and that stops
        /// the adhan. Registered at runtime, not in the manifest, because the
        /// stop has to happen in the process that owns the player, and only for
        /// the length of the adhan.
        private var screenOffReceiver: BroadcastReceiver? = null
        private var screenOffContext: Context? = null

        fun armScreenOffStop(context: Context) {
            if (screenOffReceiver != null) return
            AdhanLockscreenActivity.wasShown = false
            val app = context.applicationContext ?: context
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    if (intent?.action != Intent.ACTION_SCREEN_OFF) return
                    // Only an adhan the user could actually see on screen is
                    // stopped by the display going off. Without this guard the
                    // ordinary screen timeout would cut off an adhan whose
                    // screen never came up, which is the defect this is meant
                    // to avoid, not a feature.
                    if (!AdhanLockscreenActivity.wasShown) return
                    stopAll()
                }
            }
            val filter = IntentFilter(Intent.ACTION_SCREEN_OFF)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    app.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
                } else {
                    app.registerReceiver(receiver, filter)
                }
                screenOffReceiver = receiver
                screenOffContext = app
            } catch (e: Exception) {
                Log.e("AdhanBroadcastReceiver", "Could not listen for the screen: ${e.message}", e)
            }
        }

        private fun disarmScreenOffStop() {
            val receiver = screenOffReceiver ?: return
            val context = screenOffContext
            screenOffReceiver = null
            screenOffContext = null
            if (context == null) return
            try {
                context.unregisterReceiver(receiver)
            } catch (e: Exception) {
                Log.e("AdhanBroadcastReceiver", "Could not stop listening for the screen: ${e.message}", e)
            }
        }

        fun stopById(id: Int) {
            activeStops[id]?.invoke()
        }

        /// Every live adhan, for the notification's stop action and the app.
        fun stopAll() {
            val stops = activeStops.values.toList()
            activeStops.clear()
            for (stop in stops) {
                try {
                    stop()
                } catch (e: Exception) {
                    Log.e("AdhanBroadcastReceiver", "Stop failed: ${e.message}", e)
                }
            }
        }

        fun stop(context: Context? = null) {
            stopAll()
        }
    }
}
