package com.quran.aya

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.os.Build
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.TimeZone
import kotlin.math.*

data class WidgetM3Theme(
    val bgDrawable: Int,
    val primaryColor: Int,
    val textColor: Int,
    val subtitleColor: Int,
    val dividerColor: Int,
    val badgeBgDrawable: Int,
    val badgeTextColor: Int,
    val heroCardDrawable: Int,
    val heroCardTextColor: Int,
    val activePillDrawable: Int,
    val activePillTextColor: Int
)

data class UpcomingPrayerInfo(
    val name: String,
    val epochMs: Long,
    val formattedTime: String,
    val prayerKey: String = "",
    val allPrayersToday: Map<String, String> = emptyMap(),
    val isTomorrow: Boolean = false
)

object WidgetUtils {

    const val ACTION_PRAYER_AUTO_ADVANCE = "com.quran.aya.ACTION_PRAYER_AUTO_ADVANCE"

    fun updateAllWidgets(context: Context) {
        try {
            val widgetProviders = arrayOf(
                AyaWidgetProvider::class.java,
                AyaVerseWidgetProvider::class.java,
                AyaDhikrWidgetProvider::class.java,
                AyaHadithWidgetProvider::class.java,
                AyaTasbihWidgetProvider::class.java,
                AyaHijriWidgetProvider::class.java,
                AyaNextPrayerWidgetProvider::class.java,
                AyaAsmaulHusnaWidgetProvider::class.java,
                AyaCombinedWidgetProvider::class.java,
            )
            val appWidgetManager = AppWidgetManager.getInstance(context)
            for (provider in widgetProviders) {
                val intent = Intent(context, provider).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                }
                val ids = appWidgetManager.getAppWidgetIds(
                    ComponentName(context, provider)
                )
                if (ids != null && ids.isNotEmpty()) {
                    intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                    context.sendBroadcast(intent)
                }
            }
        } catch (_: Throwable) {}
    }

    fun getPrefs(context: Context): SharedPreferences {
        return context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
    }

    fun getSafeString(prefs: SharedPreferences, key: String, defaultVal: String): String {
        return try {
            val keyWithPrefix = if (key.startsWith("flutter.")) key else "flutter.$key"
            prefs.getString(keyWithPrefix, defaultVal) ?: prefs.getString(key, defaultVal) ?: defaultVal
        } catch (_: Throwable) {
            defaultVal
        }
    }

    fun getSafeBoolean(prefs: SharedPreferences, key: String, defaultVal: Boolean): Boolean {
        return try {
            val keyWithPrefix = if (key.startsWith("flutter.")) key else "flutter.$key"
            if (prefs.contains(keyWithPrefix)) {
                prefs.getBoolean(keyWithPrefix, defaultVal)
            } else {
                prefs.getBoolean(key, defaultVal)
            }
        } catch (_: Throwable) {
            defaultVal
        }
    }

    fun getSafeInt(prefs: SharedPreferences, key: String, defaultVal: Int): Int {
        val keyWithPrefix = if (key.startsWith("flutter.")) key else "flutter.$key"
        val targetKey = if (prefs.contains(keyWithPrefix)) keyWithPrefix else key
        return try {
            prefs.getInt(targetKey, defaultVal)
        } catch (_: Throwable) {
            try {
                prefs.getLong(targetKey, defaultVal.toLong()).toInt()
            } catch (_: Throwable) {
                try {
                    prefs.getString(targetKey, null)?.toIntOrNull() ?: defaultVal
                } catch (_: Throwable) {
                    defaultVal
                }
            }
        }
    }

    fun getSafeLong(prefs: SharedPreferences, key: String, defaultVal: Long): Long {
        val keyWithPrefix = if (key.startsWith("flutter.")) key else "flutter.$key"
        val targetKey = if (prefs.contains(keyWithPrefix)) keyWithPrefix else key
        return try {
            prefs.getLong(targetKey, defaultVal)
        } catch (_: Throwable) {
            try {
                prefs.getInt(targetKey, defaultVal.toInt()).toLong()
            } catch (_: Throwable) {
                try {
                    prefs.getString(targetKey, null)?.toLongOrNull() ?: defaultVal
                } catch (_: Throwable) {
                    defaultVal
                }
            }
        }
    }

    fun getSafeDouble(prefs: SharedPreferences, key: String, defaultVal: Double): Double {
        val keyWithPrefix = if (key.startsWith("flutter.")) key else "flutter.$key"
        val targetKey = if (prefs.contains(keyWithPrefix)) keyWithPrefix else key
        return try {
            val raw = prefs.all[targetKey] ?: return defaultVal
            when (raw) {
                is Double -> raw
                is Float -> raw.toDouble()
                is Number -> raw.toDouble()
                is String -> {
                    val stripped = raw.removePrefix("VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu")
                    stripped.toDoubleOrNull() ?: defaultVal
                }
                else -> defaultVal
            }
        } catch (_: Throwable) {
            defaultVal
        }
    }

    /**
     * Hour index that changes on the hour, in local time. Widgets that rotate
     * their content derive what to show from this, so a late or skipped system
     * update still lands on the right entry for the current hour.
     */
    fun hourSlot(): Long {
        val now = System.currentTimeMillis()
        val local = now + TimeZone.getDefault().getOffset(now)
        return Math.floorDiv(local, 3_600_000L)
    }

    /**
     * Entry for the current hour from a JSON array of objects stored in prefs.
     * Returns null when the list has not been written yet, so callers fall back
     * to the single value the app writes.
     */
    fun hourlyEntry(prefs: SharedPreferences, listKey: String): JSONObject? {
        return try {
            val raw = getSafeString(prefs, listKey, "")
            if (raw.isEmpty()) return null
            val arr = JSONArray(raw)
            if (arr.length() == 0) return null
            arr.getJSONObject(Math.floorMod(hourSlot(), arr.length().toLong()).toInt())
        } catch (e: Throwable) {
            null
        }
    }

    /** Same as [hourlyEntry] for a JSON array of plain strings. */
    fun hourlyString(prefs: SharedPreferences, listKey: String): String? {
        return try {
            val raw = getSafeString(prefs, listKey, "")
            if (raw.isEmpty()) return null
            val arr = JSONArray(raw)
            if (arr.length() == 0) return null
            val s = arr.optString(Math.floorMod(hourSlot(), arr.length().toLong()).toInt(), "")
            if (s.isEmpty()) null else s
        } catch (e: Throwable) {
            null
        }
    }

    fun getNextUpcomingPrayer(context: Context, prefs: SharedPreferences): UpcomingPrayerInfo {
        val isArabic = getSafeBoolean(prefs, "widget_is_arabic", true)
        val use24h = getSafeBoolean(prefs, "widget_time_format_24h", false)
        val nowMs = System.currentTimeMillis()

        fun formatEpochLocal(epochMs: Long, fallback: String): String {
            if (epochMs <= 0L) return fallback
            val cal = Calendar.getInstance().apply { timeInMillis = epochMs + 30_000L }
            val hour = cal.get(Calendar.HOUR_OF_DAY)
            val minute = cal.get(Calendar.MINUTE).toString().padStart(2, '0')
            if (use24h) return "${hour.toString().padStart(2, '0')}:$minute"
            val isPm = hour >= 12
            val displayHour = if (hour % 12 == 0) 12 else hour % 12
            val suffix = if (isPm) (if (isArabic) "م" else "PM") else (if (isArabic) "ص" else "AM")
            return "$displayHour:$minute $suffix"
        }

        // ── Tier 1: Multi-Day Precomputed 30-Day Schedule (Zero Drifting, Perfect Parity) ──
        val scheduleJson = getSafeString(prefs, "widget_prayer_schedule_30d", "")
        if (scheduleJson.isNotEmpty()) {
            try {
                val array = JSONArray(scheduleJson)
                for (i in 0 until array.length()) {
                    val dayObj = array.getJSONObject(i)
                    val f_ms = dayObj.optLong("f_ms", 0L)
                    val d_ms = dayObj.optLong("d_ms", 0L)
                    val a_ms = dayObj.optLong("a_ms", 0L)
                    val m_ms = dayObj.optLong("m_ms", 0L)
                    val i_ms = dayObj.optLong("i_ms", 0L)

                    val fStr = formatEpochLocal(f_ms, dayObj.optString("f_str", "--:--"))
                    val dStr = formatEpochLocal(d_ms, dayObj.optString("d_str", "--:--"))
                    val aStr = formatEpochLocal(a_ms, dayObj.optString("a_str", "--:--"))
                    val mStr = formatEpochLocal(m_ms, dayObj.optString("m_str", "--:--"))
                    val iStr = formatEpochLocal(i_ms, dayObj.optString("i_str", "--:--"))

                    val dayPrayers = listOf(
                        UpcomingPrayerInfo(if (isArabic) "الفجر" else "Fajr", f_ms, fStr, "fajr"),
                        UpcomingPrayerInfo(if (isArabic) "الظهر" else "Dhuhr", d_ms, dStr, "dhuhr"),
                        UpcomingPrayerInfo(if (isArabic) "العصر" else "Asr", a_ms, aStr, "asr"),
                        UpcomingPrayerInfo(if (isArabic) "المغرب" else "Maghrib", m_ms, mStr, "maghrib"),
                        UpcomingPrayerInfo(if (isArabic) "العشاء" else "Isha", i_ms, iStr, "isha")
                    )

                    // If any prayer today is in future:
                    for (item in dayPrayers) {
                        if (item.epochMs > nowMs) {
                            scheduleNextPrayerWidgetAlarm(context, item.epochMs)
                            val allTimes = mapOf(
                                "fajr" to fStr,
                                "dhuhr" to dStr,
                                "asr" to aStr,
                                "maghrib" to mStr,
                                "isha" to iStr
                            )
                            return item.copy(allPrayersToday = allTimes, isTomorrow = (i > 0))
                        }
                    }
                }
            } catch (_: Throwable) {}
        }

        // ── Tier 2: Stored Single-Day Epochs Fallback ──
        val fajrEpoch = getSafeLong(prefs, "widget_fajr_epoch", 0L)
        val dhuhrEpoch = getSafeLong(prefs, "widget_dhuhr_epoch", 0L)
        val asrEpoch = getSafeLong(prefs, "widget_asr_epoch", 0L)
        val maghribEpoch = getSafeLong(prefs, "widget_maghrib_epoch", 0L)
        val ishaEpoch = getSafeLong(prefs, "widget_isha_epoch", 0L)

        val fajrTime = getSafeString(prefs, "widget_prayer_fajr", "--:--")
        val dhuhrTime = getSafeString(prefs, "widget_prayer_dhuhr", "--:--")
        val asrTime = getSafeString(prefs, "widget_prayer_asr", "--:--")
        val maghribTime = getSafeString(prefs, "widget_prayer_maghrib", "--:--")
        val ishaTime = getSafeString(prefs, "widget_prayer_isha", "--:--")

        val list = listOf(
            UpcomingPrayerInfo(if (isArabic) "الفجر" else "Fajr", fajrEpoch, fajrTime, "fajr"),
            UpcomingPrayerInfo(if (isArabic) "الظهر" else "Dhuhr", dhuhrEpoch, dhuhrTime, "dhuhr"),
            UpcomingPrayerInfo(if (isArabic) "العصر" else "Asr", asrEpoch, asrTime, "asr"),
            UpcomingPrayerInfo(if (isArabic) "المغرب" else "Maghrib", maghribEpoch, maghribTime, "maghrib"),
            UpcomingPrayerInfo(if (isArabic) "العشاء" else "Isha", ishaEpoch, ishaTime, "isha")
        )

        for (item in list) {
            if (item.epochMs > nowMs) {
                scheduleNextPrayerWidgetAlarm(context, item.epochMs)
                return item.copy(allPrayersToday = mapOf(
                    "fajr" to fajrTime, "dhuhr" to dhuhrTime, "asr" to asrTime, "maghrib" to maghribTime, "isha" to ishaTime
                ))
            }
        }

        // Tier 3 used to be a second, hand-written solar calculator in this
        // file. It disagreed with the Dart one: a hardcoded +1 minute on Dhuhr
        // and "Auto" hardwired to the Egyptian method, so the widget could show
        // a time the app never showed. The widget now reads the 30-day schedule
        // the app writes (Tier 1), with the single-day epochs (Tier 2) as the
        // fallback. No prayer times are computed here.

        // ── Tier 4: Graceful Absolute Fallback ──
        val fallbackName = getSafeString(prefs, "widget_next_prayer_name", if (isArabic) "الفجر" else "Fajr")
        val fallbackEpoch = getSafeLong(prefs, "widget_next_prayer_epoch", 0L)
        val fallbackTime = getSafeString(prefs, "widget_widget_next_display", "--:--")
        val effectiveFallbackEpoch = if (fallbackEpoch > nowMs) fallbackEpoch else 0L

        if (effectiveFallbackEpoch > nowMs) {
            scheduleNextPrayerWidgetAlarm(context, effectiveFallbackEpoch)
        }

        return UpcomingPrayerInfo(fallbackName, effectiveFallbackEpoch, fallbackTime, "fajr")
    }

    fun scheduleNextPrayerWidgetAlarm(context: Context, nextEpochMs: Long) {
        if (nextEpochMs <= System.currentTimeMillis()) return
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? android.app.AlarmManager ?: return
            val appWidgetManager = AppWidgetManager.getInstance(context)

            val providers = arrayOf(
                AyaNextPrayerWidgetProvider::class.java,
                AyaCombinedWidgetProvider::class.java,
                AyaWidgetProvider::class.java
            )

            for (provider in providers) {
                val ids = appWidgetManager.getAppWidgetIds(ComponentName(context, provider))
                if (ids == null || ids.isEmpty()) continue

                val intent = Intent(context, provider).apply {
                    action = ACTION_PRAYER_AUTO_ADVANCE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                }
                val pendingIntent = PendingIntent.getBroadcast(
                    context,
                    provider.name.hashCode(),
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(android.app.AlarmManager.RTC_WAKEUP, nextEpochMs + 200L, pendingIntent)
                } else {
                    alarmManager.setExact(android.app.AlarmManager.RTC_WAKEUP, nextEpochMs + 200L, pendingIntent)
                }
            }
        } catch (_: Throwable) {}
    }

    fun getM3Theme(context: Context, prefs: SharedPreferences): WidgetM3Theme {
        val preset = getSafeString(prefs, "theme_preset", "adaptive")
        val isDark = getSafeBoolean(prefs, "widget_is_dark", true)

        // Android 12+ Dynamic System Material You Colors
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && (preset == "adaptive" || preset == "system" || preset == "monet" || preset.contains("monet"))) {
            try {
                val primary = context.getColor(android.R.color.system_accent1_500)
                val textColor = if (isDark) context.getColor(android.R.color.system_neutral1_100) else context.getColor(android.R.color.system_neutral1_900)
                val subtitleColor = if (isDark) context.getColor(android.R.color.system_neutral2_400) else context.getColor(android.R.color.system_neutral2_700)
                val dividerColor = if (isDark) Color.parseColor("#33FFFFFF") else Color.parseColor("#1F000000")

                return WidgetM3Theme(
                    bgDrawable = if (isDark) R.drawable.widget_background_dark else R.drawable.widget_background_light,
                    primaryColor = primary,
                    textColor = textColor,
                    subtitleColor = subtitleColor,
                    dividerColor = dividerColor,
                    badgeBgDrawable = if (isDark) R.drawable.active_prayer_background else R.drawable.active_prayer_background_light,
                    badgeTextColor = if (isDark) Color.BLACK else Color.WHITE,
                    heroCardDrawable = if (isDark) R.drawable.widget_hero_card_dark else R.drawable.widget_hero_card_light,
                    heroCardTextColor = primary,
                    activePillDrawable = if (isDark) R.drawable.widget_active_pill_dark else R.drawable.widget_active_pill_light,
                    activePillTextColor = primary
                )
            } catch (_: Throwable) {}
        }

        return when (preset) {
            "light", "white_monet" -> WidgetM3Theme(
                bgDrawable = R.drawable.widget_background_light,
                primaryColor = Color.parseColor("#0D9488"), // M3 Teal
                textColor = Color.parseColor("#0F172A"),
                subtitleColor = Color.parseColor("#64748B"),
                dividerColor = Color.parseColor("#E2E8F0"),
                badgeBgDrawable = R.drawable.active_prayer_background_light,
                badgeTextColor = Color.WHITE,
                heroCardDrawable = R.drawable.widget_hero_card_light,
                heroCardTextColor = Color.parseColor("#0D9488"),
                activePillDrawable = R.drawable.widget_active_pill_light,
                activePillTextColor = Color.parseColor("#0D9488")
            )
            "sepia" -> WidgetM3Theme(
                bgDrawable = R.drawable.widget_background_sepia,
                primaryColor = Color.parseColor("#8C5A2B"), // M3 Sepia Warm
                textColor = Color.parseColor("#4A3B2C"),
                subtitleColor = Color.parseColor("#7A6451"),
                dividerColor = Color.parseColor("#E5DABF"),
                badgeBgDrawable = R.drawable.active_prayer_background_sepia,
                badgeTextColor = Color.WHITE,
                heroCardDrawable = R.drawable.widget_hero_card_sepia,
                heroCardTextColor = Color.parseColor("#8C5A2B"),
                activePillDrawable = R.drawable.widget_active_pill_sepia,
                activePillTextColor = Color.parseColor("#8C5A2B")
            )
            "black" -> WidgetM3Theme(
                bgDrawable = R.drawable.widget_background_black,
                primaryColor = Color.parseColor("#E5C158"), // M3 Gold
                textColor = Color.parseColor("#E5E5E5"),
                subtitleColor = Color.parseColor("#A3A3A3"),
                dividerColor = Color.parseColor("#262626"),
                badgeBgDrawable = R.drawable.active_prayer_background,
                badgeTextColor = Color.BLACK,
                heroCardDrawable = R.drawable.widget_hero_card_dark,
                heroCardTextColor = Color.parseColor("#E5C158"),
                activePillDrawable = R.drawable.widget_active_pill_dark,
                activePillTextColor = Color.parseColor("#E5C158")
            )
            "dark", "dark_monet" -> WidgetM3Theme(
                bgDrawable = R.drawable.widget_background_dark,
                primaryColor = Color.parseColor("#E5C158"),
                textColor = Color.parseColor("#F8FAFC"),
                subtitleColor = Color.parseColor("#8E9E96"),
                dividerColor = Color.parseColor("#26E5C158"),
                badgeBgDrawable = R.drawable.active_prayer_background,
                badgeTextColor = Color.BLACK,
                heroCardDrawable = R.drawable.widget_hero_card_dark,
                heroCardTextColor = Color.parseColor("#E5C158"),
                activePillDrawable = R.drawable.widget_active_pill_dark,
                activePillTextColor = Color.parseColor("#E5C158")
            )
            else -> if (isDark) {
                WidgetM3Theme(
                    bgDrawable = R.drawable.widget_background_dark,
                    primaryColor = Color.parseColor("#E5C158"),
                    textColor = Color.parseColor("#F8FAFC"),
                    subtitleColor = Color.parseColor("#8E9E96"),
                    dividerColor = Color.parseColor("#26E5C158"),
                    badgeBgDrawable = R.drawable.active_prayer_background,
                    badgeTextColor = Color.BLACK,
                    heroCardDrawable = R.drawable.widget_hero_card_dark,
                    heroCardTextColor = Color.parseColor("#E5C158"),
                    activePillDrawable = R.drawable.widget_active_pill_dark,
                    activePillTextColor = Color.parseColor("#E5C158")
                )
            } else {
                WidgetM3Theme(
                    bgDrawable = R.drawable.widget_background_light,
                    primaryColor = Color.parseColor("#0D9488"),
                    textColor = Color.parseColor("#0F172A"),
                    subtitleColor = Color.parseColor("#64748B"),
                    dividerColor = Color.parseColor("#E2E8F0"),
                    badgeBgDrawable = R.drawable.active_prayer_background_light,
                    badgeTextColor = Color.WHITE,
                    heroCardDrawable = R.drawable.widget_hero_card_light,
                    heroCardTextColor = Color.parseColor("#0D9488"),
                    activePillDrawable = R.drawable.widget_active_pill_light,
                    activePillTextColor = Color.parseColor("#0D9488")
                )
            }
        }
    }

    fun attachLaunchAppPendingIntent(context: Context, views: RemoteViews, viewId: Int) {
        try {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(viewId, pendingIntent)
        } catch (_: Throwable) {}
    }
    // The prayer-time maths lives in Dart (lib/services/offline_prayer_service.dart).
    // One engine, one answer: the app and the widget cannot drift apart.
}
