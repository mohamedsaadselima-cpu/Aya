package com.quran.aya

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * Holds the process in the foreground for the length of one adhan.
 *
 * The recitation is still started and stopped by [AdhanBroadcastReceiver]. This
 * service exists because a background receiver is exactly what Doze, an OEM
 * task killer and the low-memory killer are allowed to take away, and an adhan
 * cut off in the middle is the worst thing this app can do. It re-posts the
 * notification the receiver already showed, on the same channel and id, so the
 * user still sees one notification, and it stops itself when the receiver stops
 * the adhan or when its own ceiling is reached.
 *
 * It is best effort on purpose: if the service cannot start, the adhan plays
 * exactly as it did before, because nothing in the audio path waits for it.
 */
class AdhanPlaybackService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private val stopRunnable = Runnable { stopSelf() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notificationId = intent?.getIntExtra(EXTRA_NOTIFICATION_ID, 0) ?: 0
        val id = if (notificationId != 0) notificationId else FALLBACK_NOTIFICATION_ID
        try {
            // The foreground service type comes from the manifest declaration,
            // so the plain call covers every API level this app supports.
            startForeground(id, buildNotification(intent))
        } catch (e: Exception) {
            Log.e(TAG, "Could not hold the adhan in the foreground: ${e.message}", e)
            stopSelf()
            return START_NOT_STICKY
        }
        val ceiling = intent?.getIntExtra(EXTRA_CEILING_MS, 0) ?: 0
        handler.removeCallbacks(stopRunnable)
        val delayMs: Long = if (ceiling > 0) ceiling.toLong() else DEFAULT_CEILING_MS
        handler.postDelayed(stopRunnable, delayMs)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(stopRunnable)
        super.onDestroy()
    }

    private fun buildNotification(intent: Intent?): android.app.Notification {
        val channelId = intent?.getStringExtra(EXTRA_CHANNEL_ID) ?: DEFAULT_CHANNEL_ID
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Adhan"
        val text = intent?.getStringExtra(EXTRA_TEXT) ?: ""
        val prayerName = intent?.getStringExtra(EXTRA_PRAYER_NAME) ?: ""

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    channelId,
                    "Adhan Alert",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Adhan playback notification"
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(false)
                }
            )
        }

        val tapIntent = packageManager.getLaunchIntentForPackage(packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP) }
        val tapPending = tapIntent?.let {
            PendingIntent.getActivity(
                this, 91010, it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
        val lockscreenIntent = Intent(this, AdhanLockscreenActivity::class.java).apply {
            putExtra("PRAYER_NAME", prayerName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val lockscreenPending = PendingIntent.getActivity(
            this, 91011, lockscreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val icon = resources.getIdentifier("ic_notification", "drawable", packageName)

        // The same gold and the same app icon the receiver's copy carries, so
        // the notification does not change colour when this service takes it
        // over for the length of the adhan.
        val largeIconRes = resources.getIdentifier(
            "ic_notification_large", "drawable", packageName
        )
        val largeIcon = if (largeIconRes != 0) {
            BitmapFactory.decodeResource(resources, largeIconRes)
        } else null

        return NotificationCompat.Builder(this, channelId)
            .setSmallIcon(if (icon != 0) icon else android.R.drawable.ic_popup_reminder)
            .setContentTitle(title)
            .setContentText(text)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setFullScreenIntent(lockscreenPending, true)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(tapPending)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setColor(if (adhanThemeIsCream(this)) 0xFF8F6425.toInt() else 0xFFE3C08A.toInt())
            .setLargeIcon(largeIcon)
            .build()
    }

    companion object {
        private const val TAG = "AdhanPlaybackService"
        private const val FALLBACK_NOTIFICATION_ID = 41001
        private const val DEFAULT_CEILING_MS = 10 * 60 * 1000L

        private const val EXTRA_NOTIFICATION_ID = "NOTIFICATION_ID"
        private const val EXTRA_CHANNEL_ID = "CHANNEL_ID"
        private const val DEFAULT_CHANNEL_ID = "adhan_alert_v5"
        private const val EXTRA_TITLE = "TITLE"
        private const val EXTRA_TEXT = "TEXT"
        private const val EXTRA_PRAYER_NAME = "PRAYER"
        private const val EXTRA_CEILING_MS = "CEILING_MS"

        /// Starts the foreground hold. Never throws into the caller.
        fun start(
            context: Context,
            notificationId: Int,
            channelId: String,
            title: String,
            text: String,
            prayerName: String,
            ceilingMs: Int
        ) {
            try {
                val intent = Intent(context, AdhanPlaybackService::class.java).apply {
                    putExtra(EXTRA_NOTIFICATION_ID, notificationId)
                    putExtra(EXTRA_CHANNEL_ID, channelId)
                    putExtra(EXTRA_TITLE, title)
                    putExtra(EXTRA_TEXT, text)
                    putExtra(EXTRA_PRAYER_NAME, prayerName)
                    putExtra(EXTRA_CEILING_MS, ceilingMs)
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (e: Exception) {
                Log.e(TAG, "Could not start the adhan foreground hold: ${e.message}", e)
            }
        }

        /// Ends the hold. Safe to call when it was never started.
        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, AdhanPlaybackService::class.java))
            } catch (e: Exception) {
                Log.e(TAG, "Could not stop the adhan foreground hold: ${e.message}", e)
            }
        }
    }
}
