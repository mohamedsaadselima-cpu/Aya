package com.quran.aya

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import androidx.core.app.NotificationCompat
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

/**
 * Announcements sent from the Firebase console to every install of the play
 * build: a new version, a notice, a message for the readers.
 *
 * It lives in the play source set on purpose. The fdroid flavor carries no
 * Firebase at all, and this file is not compiled into it, so nothing here can
 * pull Play services into that build.
 *
 * The notification is posted by the app, not by the system, so it keeps the
 * app's icon and the gold that every other notification in the app uses. The
 * accent follows the theme the same way the adhan banner does.
 */
class AyaPushService : FirebaseMessagingService() {

    override fun onMessageReceived(message: RemoteMessage) {
        val data = message.data
        val title = message.notification?.title
            ?: data["title"]
            ?: getString(R.string.app_name)
        val body = message.notification?.body ?: data["body"] ?: return
        post(title, body)
    }

    private fun post(title: String, body: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                getString(R.string.push_channel_name),
                NotificationManager.IMPORTANCE_DEFAULT
            )
            channel.description = getString(R.string.push_channel_description)
            manager.createNotificationChannel(channel)
        }

        val tapIntent = packageManager
            .getLaunchIntentForPackage(packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP) }
        val tapPending = tapIntent?.let {
            PendingIntent.getActivity(
                this, 0, it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        val iconRes = resources.getIdentifier("ic_notification", "drawable", packageName)
        val largeRes = resources.getIdentifier("ic_notification_large", "drawable", packageName)
        val largeIcon = if (largeRes != 0) {
            BitmapFactory.decodeResource(resources, largeRes)
        } else {
            null
        }

        // The same gold rule as the adhan notification: the pale gold on the
        // dark theme, the deep gold on the cream one, where the pale one would
        // disappear against a light shade.
        val accent = if (adhanThemeIsCream(this)) 0xFF8F6425.toInt() else 0xFFE3C08A.toInt()

        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(if (iconRes != 0) iconRes else android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setColor(accent)
            .setLargeIcon(largeIcon)
            .setAutoCancel(true)
            .setContentIntent(tapPending)
            .build()

        manager.notify(body.hashCode(), notification)
    }

    companion object {
        const val CHANNEL_ID = "aya_announcements"
    }
}
