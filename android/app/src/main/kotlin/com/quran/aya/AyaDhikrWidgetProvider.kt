package com.quran.aya

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import android.graphics.Color
import android.util.Log

class AyaDhikrWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        // Rotation period. The system calls onUpdate about hourly
        // (updatePeriodMillis, inexact, no wake lock or service). The text is
        // computed from the clock on every redraw, so a skipped or late update
        // still shows a valid dhikr for the current slot.
        private const val SLOT_MS = 60L * 60 * 1000

        private val DHIKRS = listOf(
            "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
            "لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ",
            "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ",
            "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ",
            "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ",
            "الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ",
            "لَا إِلَٰهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ",
            "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ",
        )

        fun currentDhikr(prefs: android.content.SharedPreferences): String {
            // The list the app writes wins, so the widget rotates through the
            // same adhkar as the rest of the app; the built-ins are the fallback.
            WidgetUtils.hourlyString(prefs, "widget_dhikr_list")?.let { return it }
            val now = System.currentTimeMillis()
            val local = now + java.util.TimeZone.getDefault().getOffset(now)
            val slot = Math.floorDiv(local, SLOT_MS)
            return DHIKRS[Math.floorMod(slot, DHIKRS.size.toLong()).toInt()]
        }

        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            try {
                val views = RemoteViews(context.packageName, R.layout.aya_dhikr_widget)
                val prefs = WidgetUtils.getPrefs(context)

                val isArabic = WidgetUtils.getSafeBoolean(prefs, "widget_is_arabic", true)
                val isDark = WidgetUtils.getSafeBoolean(prefs, "widget_is_dark", true)
                // Rotate with the clock: a new dhikr every hour.
                val text = currentDhikr(prefs)

                val bgRes = if (isDark) R.drawable.widget_background_dark else R.drawable.widget_background_light
                val titleColor = if (isDark) Color.parseColor("#E5C158") else Color.parseColor("#0D9488")
                val subtitleColor = if (isDark) Color.parseColor("#94A3B8") else Color.parseColor("#64748B")
                val textColor = if (isDark) Color.parseColor("#F8FAFC") else Color.parseColor("#0F172A")
                val dividerColor = if (isDark) Color.parseColor("#33E5C158") else Color.parseColor("#CBD5E1")

                views.setInt(R.id.widget_root, "setBackgroundResource", bgRes)
                views.setTextViewText(R.id.widget_title, if (isArabic) "ذكر اليوم" else "Dhikr of the Day")
                views.setTextColor(R.id.widget_title, titleColor)
                views.setTextViewText(R.id.widget_subtitle, if (isArabic) "الندى" else "Al Nada")
                views.setTextColor(R.id.widget_subtitle, subtitleColor)
                views.setInt(R.id.widget_divider, "setBackgroundColor", dividerColor)

                views.setTextViewText(R.id.widget_dhikr_text, text)
                views.setTextColor(R.id.widget_dhikr_text, textColor)

                WidgetUtils.attachLaunchAppPendingIntent(context, views, R.id.widget_root)

                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (e: Throwable) {
                Log.e("AyaDhikrWidgetProvider", "Error updating dhikr widget: ${e.message}", e)
            }
        }
    }
}
