package com.quran.aya

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.os.Build
import android.util.Log

/// The adhan and the pre-adhan alert play on the alarm stream, so how loud they
/// come out is the phone's alarm volume, not anything the app sets on its
/// player. When that stream is turned down the adhan is quiet however loud the
/// file is, which is exactly what a user hears as "the test is quiet but the
/// preview is loud": the preview plays on the media stream.
///
/// So the stream itself is lifted to its maximum for the length of the sound
/// and put back afterwards. The level it had is written down before it is
/// raised, so a process killed mid-adhan cannot leave the phone pinned at
/// maximum: the next adhan or alert restores it first.
object AlarmVolume {
    private const val PREFS = "aya_alarm_volume"
    private const val KEY_BEFORE = "before"
    private const val KEY_RAISED = "raised"
    private const val TAG = "AlarmVolume"

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun manager(context: Context) =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    /// Puts back a level left behind by a run that was killed before it could
    /// restore it. Safe to call when nothing is outstanding.
    fun restoreLeftover(context: Context) = restore(context)

    /// Raises the alarm stream to its maximum, remembering what it was.
    fun raise(context: Context) {
        val am = manager(context)
        val max = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
        val current = am.getStreamVolume(AudioManager.STREAM_ALARM)
        val p = prefs(context)
        // Only the first raise of an overlap records the level; a second raise
        // would otherwise record the already-raised maximum as the value to go
        // back to.
        if (!p.getBoolean(KEY_RAISED, false)) {
            p.edit().putInt(KEY_BEFORE, current).putBoolean(KEY_RAISED, true).commit()
        }
        if (current >= max) return
        try {
            am.setStreamVolume(AudioManager.STREAM_ALARM, max, 0)
        } catch (e: Exception) {
            Log.e(TAG, "Could not raise the alarm volume: ${e.message}", e)
        }
    }

    /// Puts the alarm stream back to the level it had before the sound started.
    fun restore(context: Context) {
        val p = prefs(context)
        if (!p.getBoolean(KEY_RAISED, false)) return
        val before = p.getInt(KEY_BEFORE, -1)
        if (before >= 0) {
            try {
                manager(context).setStreamVolume(AudioManager.STREAM_ALARM, before, 0)
            } catch (e: Exception) {
                Log.e(TAG, "Could not restore the alarm volume: ${e.message}", e)
            }
        }
        p.edit().remove(KEY_BEFORE).putBoolean(KEY_RAISED, false).commit()
    }

    /// Transient focus for the alarm, so a call or another player does not
    /// duck or override the adhan.
    fun requestFocus(context: Context) {
        val am = manager(context)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(attributes)
                    .build()
                am.requestAudioFocus(request)
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(null, AudioManager.STREAM_ALARM, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Could not take audio focus: ${e.message}", e)
        }
    }

    fun abandonFocus(context: Context) {
        val am = manager(context)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                am.abandonAudioFocusRequest(
                    AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                        .setAudioAttributes(
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ALARM)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build()
                        )
                        .build()
                )
            } else {
                @Suppress("DEPRECATION")
                am.abandonAudioFocus(null)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Could not abandon audio focus: ${e.message}", e)
        }
    }

    /// How long to hold the raised level for a channel sound, which the app
    /// cannot observe finishing: the tone's own length plus two seconds, and
    /// twenty seconds when it is a sound the app does not ship.
    fun toneWindowMs(context: Context, rawName: String?): Long {
        if (rawName == null) return 20_000L
        val id = context.resources.getIdentifier(rawName, "raw", context.packageName)
        if (id == 0) return 20_000L
        val retriever = MediaMetadataRetriever()
        return try {
            val afd = context.resources.openRawResourceFd(id) ?: return 20_000L
            retriever.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            afd.close()
            val ms = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull() ?: 20_000L
            ms.coerceIn(1_000L, 200_000L) + 2_000L
        } catch (e: Exception) {
            Log.e(TAG, "Could not read the tone length: ${e.message}", e)
            20_000L
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {}
        }
    }
}
