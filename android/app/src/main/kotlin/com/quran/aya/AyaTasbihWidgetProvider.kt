package com.quran.aya

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.graphics.Color
import android.util.Log
import org.json.JSONArray

class AyaTasbihWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        try {
            when (intent.action) {
                ACTION_INCREMENT -> increment(context)
                ACTION_NEXT_DHIKR -> switchToNextDhikr(context)
            }
        } catch (e: Throwable) {
            Log.e("AyaTasbihWidgetProvider", "Error in onReceive: ${e.message}", e)
        }
    }

    private fun refreshAll(context: Context) {
        val appWidgetManager = AppWidgetManager.getInstance(context)
        val componentName = ComponentName(context, AyaTasbihWidgetProvider::class.java)
        for (id in appWidgetManager.getAppWidgetIds(componentName)) {
            updateAppWidget(context, appWidgetManager, id)
        }
    }

    private fun increment(context: Context) {
        val prefs = WidgetUtils.getPrefs(context)
        val activeName = WidgetUtils.getSafeString(prefs, "active_dhikr_name", "SubhanAllah")
        val countKey = WidgetUtils.getSafeString(
            prefs, "widget_tasbih_count_key", "tasbih_count_$activeName"
        )
        // The per-dhikr count is the source of truth. There is no target
        // wrap-around: the count only goes up until the user resets it in the app.
        val stored = WidgetUtils.getSafeInt(prefs, countKey, -1)
        var count = if (stored >= 0) stored else WidgetUtils.getSafeInt(prefs, "widget_tasbih_count", 0)
        count++

        prefs.edit()
            .putLong("flutter.widget_tasbih_count", count.toLong())
            .putLong("flutter.$countKey", count.toLong())
            .apply()
        refreshAll(context)
    }

    private fun switchToNextDhikr(context: Context) {
        val prefs = WidgetUtils.getPrefs(context)
        val list = loadDhikrList(prefs)
        if (list.isEmpty()) return
        val activeKey = WidgetUtils.getSafeString(
            prefs, "active_dhikr_key",
            WidgetUtils.getSafeString(prefs, "active_dhikr_name", "SubhanAllah")
        )
        val idx = list.indexOfFirst { it.key == activeKey }
        val next = list[(idx + 1) % list.size]
        val countKey = "tasbih_count_${next.key}"
        val count = maxOf(0, WidgetUtils.getSafeInt(prefs, countKey, 0))

        prefs.edit()
            .putString("flutter.active_dhikr_key", next.key)
            .putString("flutter.active_dhikr_name", next.name)
            .putString("flutter.widget_tasbih_count_key", countKey)
            .putString("flutter.widget_tasbih_dhikr", next.arabic)
            .putLong("flutter.widget_tasbih_count", count.toLong())
            .putLong("flutter.widget_tasbih_target", next.target.toLong())
            .apply()
        refreshAll(context)
    }

    private data class Dhikr(val key: String, val name: String, val arabic: String, val target: Int)

    private fun loadDhikrList(prefs: android.content.SharedPreferences): List<Dhikr> {
        val out = mutableListOf<Dhikr>()
        try {
            val json = WidgetUtils.getSafeString(prefs, "widget_tasbih_list", "")
            if (json.isNotEmpty()) {
                val arr = JSONArray(json)
                for (i in 0 until arr.length()) {
                    val o = arr.getJSONObject(i)
                    val key = o.optString("key")
                    if (key.isEmpty()) continue
                    out.add(Dhikr(key, o.optString("name", key), o.optString("arabic"), o.optInt("target", 33)))
                }
            }
        } catch (e: Throwable) {
            Log.e("AyaTasbihWidgetProvider", "Bad dhikr list: ${e.message}", e)
        }
        // Offline fallback until the app has written its list (built-ins only).
        return if (out.isNotEmpty()) out else listOf(
            Dhikr("SubhanAllah", "SubhanAllah", "سُبْحَانَ ٱللَّٰهِ", 33),
            Dhikr("Alhamdulillah", "Alhamdulillah", "ٱلْحَمْدُ لِلَّٰهِ", 33),
            Dhikr("Allahu Akbar", "Allahu Akbar", "ٱللَّٰهُ أَكْبَرُ", 34),
            Dhikr("Astaghfirullah", "Astaghfirullah", "أَسْتَغْفِرُ ٱللَّٰهَ", 100),
            Dhikr("La ilaha illallah", "La ilaha illallah", "لَا إِلَٰهَ إِلَّا ٱللَّٰهُ", 100),
        )
    }

    companion object {
        const val ACTION_INCREMENT = "com.quran.aya.INCREMENT_TASBIH"
        const val ACTION_NEXT_DHIKR = "com.quran.aya.NEXT_DHIKR_TASBIH"

        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            try {
                val views = RemoteViews(context.packageName, R.layout.aya_tasbih_widget)
                val prefs = WidgetUtils.getPrefs(context)

                val isArabic = WidgetUtils.getSafeBoolean(prefs, "widget_is_arabic", true)
                val isDark = WidgetUtils.getSafeBoolean(prefs, "widget_is_dark", true)
                val dhikrText = WidgetUtils.getSafeString(prefs, "widget_tasbih_dhikr", "سُبْحَانَ ٱللَّٰهِ")
                val activeName = WidgetUtils.getSafeString(prefs, "active_dhikr_name", "SubhanAllah")
                val countKey = WidgetUtils.getSafeString(
                    prefs, "widget_tasbih_count_key", "tasbih_count_$activeName"
                )
                val stored = WidgetUtils.getSafeInt(prefs, countKey, -1)
                val count = if (stored >= 0) stored else WidgetUtils.getSafeInt(prefs, "widget_tasbih_count", 0)
                val target = WidgetUtils.getSafeInt(prefs, "widget_tasbih_target", 33)

                val bgRes = if (isDark) R.drawable.widget_background_dark else R.drawable.widget_background_light
                val titleColor = if (isDark) Color.parseColor("#E5C158") else Color.parseColor("#0D9488")
                val subtitleColor = if (isDark) Color.parseColor("#94A3B8") else Color.parseColor("#64748B")
                val textColor = if (isDark) Color.parseColor("#F8FAFC") else Color.parseColor("#0F172A")
                val dividerColor = if (isDark) Color.parseColor("#33E5C158") else Color.parseColor("#CBD5E1")

                val badgeBg = if (isDark) R.drawable.active_prayer_background else R.drawable.active_prayer_background_light
                val badgeTextColor = if (isDark) Color.BLACK else Color.WHITE

                views.setInt(R.id.widget_root, "setBackgroundResource", bgRes)
                views.setTextViewText(R.id.widget_title, if (isArabic) "السبحة الإلكترونية" else "Tasbih Counter")
                views.setTextColor(R.id.widget_title, titleColor)
                views.setTextViewText(R.id.widget_subtitle, if (isArabic) "الندى" else "Al Nada")
                views.setTextColor(R.id.widget_subtitle, subtitleColor)
                views.setInt(R.id.widget_divider, "setBackgroundColor", dividerColor)

                views.setTextViewText(R.id.widget_tasbih_dhikr, dhikrText)
                views.setTextColor(R.id.widget_tasbih_dhikr, textColor)
                views.setTextColor(R.id.widget_tasbih_switch, titleColor)

                // Past the target the count just keeps rising; no "x / y" overflow.
                val displayCountText = if (target > 0 && count < target) "$count / $target" else "$count"
                views.setTextViewText(R.id.widget_tasbih_count, displayCountText)
                views.setTextColor(R.id.widget_tasbih_count, badgeTextColor)
                views.setInt(R.id.widget_tasbih_count_container, "setBackgroundResource", badgeBg)

                val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                val incrementIntent = Intent(context, AyaTasbihWidgetProvider::class.java).apply {
                    action = ACTION_INCREMENT
                }
                val incrementPending = PendingIntent.getBroadcast(context, 0, incrementIntent, flags)
                views.setOnClickPendingIntent(R.id.widget_root, incrementPending)
                views.setOnClickPendingIntent(R.id.widget_tasbih_count_container, incrementPending)

                val nextIntent = Intent(context, AyaTasbihWidgetProvider::class.java).apply {
                    action = ACTION_NEXT_DHIKR
                }
                val nextPending = PendingIntent.getBroadcast(context, 1, nextIntent, flags)
                // Only the small switch icon changes the dhikr. The dhikr text
                // used to switch too, and it fills most of the widget, so
                // ordinary counting taps kept jumping to another dhikr's count.
                views.setOnClickPendingIntent(R.id.widget_tasbih_switch, nextPending)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (e: Throwable) {
                Log.e("AyaTasbihWidgetProvider", "Error updating tasbih widget: ${e.message}", e)
            }
        }
    }
}
