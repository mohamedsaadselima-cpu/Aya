package com.quran.aya

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import android.graphics.Color
import android.util.Log

class AyaHadithWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        @Volatile private var cache: org.json.JSONArray? = null
        @Volatile private var cacheDay: Int = -1

        private fun dailyHadith(context: Context): org.json.JSONObject? {
            return try {
                var arr = cache
                if (arr == null) {
                    arr = context.assets.open("daily_hadith.json").use {
                        org.json.JSONArray(it.readBytes().toString(Charsets.UTF_8))
                    }
                    cache = arr
                }
                if (arr.length() == 0) return null
                // Local calendar day number, so it rotates at local midnight.
                val now = System.currentTimeMillis()
                val day = Math.floorDiv(now + java.util.TimeZone.getDefault().getOffset(now), 86_400_000L)
                arr.getJSONObject(Math.floorMod(day, arr.length().toLong()).toInt())
            } catch (e: Throwable) {
                Log.e("AyaHadithWidgetProvider", "Daily hadith asset unavailable: ${e.message}", e)
                null
            }
        }

        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            try {
                val views = RemoteViews(context.packageName, R.layout.aya_hadith_widget)
                val prefs = WidgetUtils.getPrefs(context)

                val isArabic = WidgetUtils.getSafeBoolean(prefs, "widget_is_arabic", true)
                val isDark = WidgetUtils.getSafeBoolean(prefs, "widget_is_dark", true)
                var text = WidgetUtils.getSafeString(prefs, "widget_hadith_text", "إنما الأعمال بالنيات وإنما لكل امرئ ما نوى")
                var ref = WidgetUtils.getSafeString(prefs, "widget_hadith_ref", "رواه البخاري ومسلم")
                // Daily pick from the bundled offline list; falls back to the
                // app-written prefs above if the asset cannot be read.
                dailyHadith(context)?.let { o ->
                    text = o.optString("t", text)
                    val book = o.optString(if (isArabic) "a" else "e")
                    val grade = o.optString(if (isArabic) "ga" else "ge")
                    ref = "$book ${o.optInt("n")} · $grade"
                }

                // Hourly rotation from the list the app writes; the bundled
                // asset and the single pref above stay as fallbacks.
                WidgetUtils.hourlyEntry(prefs, "widget_hadith_list")?.let { o ->
                    text = o.optString("t", text)
                    ref = o.optString("r", ref)
                }
                val bgRes = if (isDark) R.drawable.widget_background_dark else R.drawable.widget_background_light
                val titleColor = if (isDark) Color.parseColor("#E5C158") else Color.parseColor("#0D9488")
                val subtitleColor = if (isDark) Color.parseColor("#94A3B8") else Color.parseColor("#64748B")
                val textColor = if (isDark) Color.parseColor("#F8FAFC") else Color.parseColor("#0F172A")
                val refColor = if (isDark) Color.parseColor("#E5C158") else Color.parseColor("#0D9488")
                val dividerColor = if (isDark) Color.parseColor("#33E5C158") else Color.parseColor("#CBD5E1")

                views.setInt(R.id.widget_root, "setBackgroundResource", bgRes)
                views.setTextViewText(R.id.widget_title, if (isArabic) "حديث اليوم" else "Hadith of the Day")
                views.setTextColor(R.id.widget_title, titleColor)
                views.setTextViewText(R.id.widget_subtitle, if (isArabic) "الندى" else "Al Nada")
                views.setTextColor(R.id.widget_subtitle, subtitleColor)
                views.setInt(R.id.widget_divider, "setBackgroundColor", dividerColor)

                views.setTextViewText(R.id.widget_hadith_text, text)
                views.setTextColor(R.id.widget_hadith_text, textColor)
                views.setTextViewText(R.id.widget_hadith_ref, ref)
                views.setTextColor(R.id.widget_hadith_ref, refColor)

                WidgetUtils.attachLaunchAppPendingIntent(context, views, R.id.widget_root)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (e: Throwable) {
                Log.e("AyaHadithWidgetProvider", "Error updating hadith widget: ${e.message}", e)
            }
        }
    }
}
