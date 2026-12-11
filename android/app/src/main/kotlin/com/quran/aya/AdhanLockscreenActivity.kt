package com.quran.aya

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

// The app's own palette, copied from lib/theme/aya_design.dart, so the adhan
// moment is drawn in the colours of every screen behind it instead of in a
// palette of its own. Keep these in step with that file.
//
// Both palettes live here because the banner has to match whichever theme the
// app is set to. applyAdhanPalette() picks one before any view is built.
private var GROUND = 0xFF04150F.toInt()
private var GROUND_DEEP = 0xFF020F0A.toInt()
private var PANEL_TOP = 0xFF072019.toInt()
private var PANEL_BOTTOM = 0xFF0A2A20.toInt()
private var GOLD = 0xFFE3C08A.toInt()
private var GOLD_LIGHT = 0xFFF8E6C2.toInt()
private var GOLD_MID = 0xFFC9A25F.toInt()
private var TEXT_SECONDARY = 0xFF8CA396.toInt()
private var HAIRLINE = 0x29E3C08A.toInt()

// The two washes every screen carries: the green glow at the top and the faint
// gold one at the bottom. Aya.topGlow and Aya.bottomGlow.
private var TOP_GLOW_IN = 0x801F5F46.toInt()
private var TOP_GLOW_OUT = 0x001F5F46
private var BOTTOM_GLOW_IN = 0x1AE3C08A.toInt()
private var BOTTOM_GLOW_OUT = 0x00E3C08A

/**
 * Switch the palette to the one the app is set to.
 *
 * The cream set is not a tint of the dark one: the three gold roles invert.
 * On the dark ground the brightest gold is the emphatic one; on cream the
 * emphatic role has to be the darkest, or the banner text washes out. Each
 * value is the same token lib/theme/aya_design.dart hands the Flutter screens.
 */
internal fun applyAdhanPalette(cream: Boolean) {
    if (cream) {
        // «ندى بارد»: the day palette the app ships, the same values as the
        // _dew* tokens in lib/theme/aya_design.dart.
        GROUND = 0xFFEDF2EE.toInt()
        GROUND_DEEP = 0xFFE6EDE8.toInt()
        PANEL_TOP = 0xFFFFFFFF.toInt()
        PANEL_BOTTOM = 0xFFDDE9E2.toInt()
        GOLD = 0xFF7B5C12.toInt()
        GOLD_LIGHT = 0xFFA8832F.toInt()
        GOLD_MID = 0xFF83601C.toInt()
        TEXT_SECONDARY = 0xFF4A6356.toInt()
        HAIRLINE = 0x330F5238.toInt()
        TOP_GLOW_IN = 0x8CD8E8DF.toInt()
        TOP_GLOW_OUT = 0x00D8E8DF
        BOTTOM_GLOW_IN = 0x1AA8832F.toInt()
        BOTTOM_GLOW_OUT = 0x00A8832F
    } else {
        GROUND = 0xFF04150F.toInt()
        GROUND_DEEP = 0xFF020F0A.toInt()
        PANEL_TOP = 0xFF072019.toInt()
        PANEL_BOTTOM = 0xFF0A2A20.toInt()
        GOLD = 0xFFE3C08A.toInt()
        GOLD_LIGHT = 0xFFF8E6C2.toInt()
        GOLD_MID = 0xFFC9A25F.toInt()
        TEXT_SECONDARY = 0xFF8CA396.toInt()
        HAIRLINE = 0x29E3C08A.toInt()
        TOP_GLOW_IN = 0x801F5F46.toInt()
        TOP_GLOW_OUT = 0x001F5F46
        BOTTOM_GLOW_IN = 0x1AE3C08A.toInt()
        BOTTOM_GLOW_OUT = 0x00E3C08A
    }
}

/**
 * True when the app is in the day palette.
 *
 * The stored value is the one lib/theme/theme_controller.dart writes: 'dew'
 * for day, 'dark' for night, 'auto' for follow the phone. 'cream' is the value
 * earlier builds wrote for the day palette and still counts as day, so an
 * upgrade never flips a reader's screen.
 */
internal fun adhanThemeIsCream(context: Context): Boolean {
    val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
    return when (prefs.getString("flutter.aya_theme_mode", "dark")) {
        "dew", "cream", "day" -> true
        "auto" -> {
            val nightMode = (context.resources.configuration.uiMode and
                android.content.res.Configuration.UI_MODE_NIGHT_MASK) ==
                android.content.res.Configuration.UI_MODE_NIGHT_YES
            !nightMode
        }
        else -> false
    }
}

/**
 * The gold a notification is tinted with: the day gold in the dew palette, the
 * night gold in the dark one. One function so the adhan, the pre-adhan alert
 * and the media notification can never disagree with the app around them.
 */
internal fun ayaNotificationAccent(context: Context): Int =
    if (adhanThemeIsCream(context)) 0xFF7B5C12.toInt() else 0xFFE3C08A.toInt()

/**
 * The ground the banner sits on.
 *
 * Painted rather than layered from drawables so the two washes land where the
 * Flutter screens put them: green at the top edge, gold at the bottom.
 */
private class AdhanGround(context: Context) : View(context) {

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)

    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        if (w <= 0f || h <= 0f) return
        canvas.drawColor(GROUND_DEEP)

        paint.shader = RadialGradient(
            w / 2f,
            -0.85f * h,
            1.15f * w,
            TOP_GLOW_IN,
            TOP_GLOW_OUT,
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, w, h, paint)

        paint.shader = RadialGradient(
            w / 2f,
            1.06f * h,
            0.85f * w,
            BOTTOM_GLOW_IN,
            BOTTOM_GLOW_OUT,
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, w, h, paint)
        paint.shader = null
    }
}

/**
 * The adhan moment, raised over the lock screen by a full-screen intent.
 *
 * A long horizontal banner, not a full-screen takeover: the app's deep green
 * ground and its two washes, the wordmark in gold, and a band carrying the
 * prayer name with the app's mark held in a gold-framed medallion on the right.
 * Every string it shows is the one it showed before: the prayer name, the time,
 * the stop button and the open button keep their wording and their function.
 */
class AdhanLockscreenActivity : Activity() {

    companion object {
        /// True once this screen has been shown for the adhan now playing. The
        /// screen-off stop reads it, so the side button silences only an adhan
        /// the user could see: a display timeout on an adhan whose screen never
        /// came up must not stop it.
        @Volatile
        var wasShown: Boolean = false
    }

    private val handler = Handler(Looper.getMainLooper())

    /// Leaves as soon as the adhan stops, so the keep-awake below can never
    /// outlive the recitation and leave a lit screen behind.
    private val adhanEnded = object : Runnable {
        override fun run() {
            if (!AdhanBroadcastReceiver.isPlaying()) {
                finish()
                return
            }
            handler.postDelayed(this, 1000L)
        }
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private fun px(value: Float): Float = value * resources.displayMetrics.density

    /**
     * One of the app's own faces, out of the Flutter asset bundle the APK
     * already carries. If the bundle is ever laid out differently the screen
     * still draws, in the platform face, rather than failing to open.
     */
    private fun appFace(asset: String, fallback: Typeface): Typeface = try {
        Typeface.createFromAsset(assets, asset)
    } catch (t: Throwable) {
        fallback
    }

    /** A vertical gap: full width, a fixed height. */
    private fun gapV(heightPx: Int): View = View(this).apply {
        layoutParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            heightPx
        )
    }

    /** A horizontal gap: a fixed width, the row's full height. */
    private fun gapH(widthPx: Int): View = View(this).apply {
        layoutParams = LinearLayout.LayoutParams(
            widthPx,
            LinearLayout.LayoutParams.MATCH_PARENT
        )
    }

    private fun weightSpacer(): View = View(this).apply {
        layoutParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            0,
            1f
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Show over lockscreen and turn screen on for emergency Adhan alert
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        // Hold the display awake for as long as this screen is up. Turning the
        // screen on is not the same as keeping it on: from Android 8.1 the
        // setTurnScreenOn call above wakes the display once and the system
        // timeout then puts it back to sleep. With the side button now stopping
        // the adhan on a screen-off, that timeout would cut the adhan off by
        // itself on any phone left alone.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        // Determine language consistently with AdhanBroadcastReceiver
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        // Pick the palette before any view is built, so nothing is drawn in
        // the other theme's colours first.
        applyAdhanPalette(
            prefs.getString("flutter.aya_theme_mode", "dark") == "cream"
        )
        val notifLang = prefs.getString("flutter.notification_lang", "follow_app") ?: "follow_app"
        val isAr = when (notifLang) {
            "ar" -> true
            "en" -> false
            else -> if (prefs.contains("flutter.lang_code")) {
                prefs.getString("flutter.lang_code", "ar") == "ar"
            } else if (prefs.contains("flutter.widget_is_arabic")) {
                prefs.getBoolean("flutter.widget_is_arabic", true)
            } else {
                Locale.getDefault().language == "ar"
            }
        }

        // Receive raw prayer name
        val rawPrayerName = intent.getStringExtra("PRAYER_NAME") ?: "dhuhr"
        val lowerPrayer = rawPrayerName.lowercase()

        // Pure Arabic Prayer Names
        val prayerNameAr = when {
            lowerPrayer.contains("fajr") || lowerPrayer.contains("فجر") -> "الفجر"
            lowerPrayer.contains("dhuhr") || lowerPrayer.contains("ظهر") -> "الظهر"
            lowerPrayer.contains("asr") || lowerPrayer.contains("عصر") -> "العصر"
            lowerPrayer.contains("maghrib") || lowerPrayer.contains("مغرب") -> "المغرب"
            lowerPrayer.contains("isha") || lowerPrayer.contains("عشاء") -> "العشاء"
            else -> rawPrayerName
        }

        // Pure English Prayer Names
        val prayerNameEn = when {
            lowerPrayer.contains("fajr") || lowerPrayer.contains("فجر") -> "Fajr"
            lowerPrayer.contains("dhuhr") || lowerPrayer.contains("ظهر") -> "Dhuhr"
            lowerPrayer.contains("asr") || lowerPrayer.contains("عصر") -> "Asr"
            lowerPrayer.contains("maghrib") || lowerPrayer.contains("مغرب") -> "Maghrib"
            lowerPrayer.contains("isha") || lowerPrayer.contains("عشاء") -> "Isha"
            else -> rawPrayerName.replaceFirstChar { if (it.isLowerCase()) it.titlecase(Locale.ROOT) else it.toString() }
        }

        val callText = if (isAr) "حيَّ على الصلاة" else "Come to Prayer"
        val bannerText = if (isAr) "حان الآن موعد أذان $prayerNameAr" else "It is now time for $prayerNameEn Prayer"
        val stopButtonText = if (isAr) "إيقاف الأذان" else "Stop Adhan"
        val openAppButtonText = if (isAr) "فتح التطبيق" else "Open Aya App"

        // The clock keeps two digits for the minute, always: "h:mm a" gives
        // ٥:٠٥ and never ٥:٥. It is drawn left to right, the way a clock reads,
        // so the number cannot be flipped by the Arabic line around it.
        val currentTimeStr = SimpleDateFormat("h:mm a", if (isAr) Locale("ar") else Locale.ENGLISH).format(Date())

        // The app's faces, out of the bundle it already ships.
        val amiri = appFace(
            "flutter_assets/assets/fonts/Amiri-Bold.ttf",
            Typeface.create(Typeface.SERIF, Typeface.BOLD)
        )
        val kufi = appFace(
            "flutter_assets/assets/fonts/NotoKufiArabic-Variable.ttf",
            Typeface.create(Typeface.DEFAULT, Typeface.NORMAL)
        )
        val sans = appFace(
            "flutter_assets/assets/fonts/NotoSansArabic-Variable.ttf",
            Typeface.create(Typeface.DEFAULT, Typeface.NORMAL)
        )
        val kufiBold = Typeface.create(kufi, Typeface.BOLD)

        // The banner keeps the reference's proportion whatever the screen is:
        // 2.9 to 1, so it reads as a band and never as a panel.
        val screenWidthDp = resources.displayMetrics.widthPixels / resources.displayMetrics.density
        val bannerHeight = ((screenWidthDp - 32f) / 2.9f).toInt().coerceAtLeast(dp(96))
        val medallionSize = (bannerHeight * 0.58f).toInt().coerceAtMost(dp(72))

        val root = FrameLayout(this)
        root.addView(
            AdhanGround(this),
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )

        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(16), dp(24), dp(16), dp(26))
            layoutDirection = if (isAr) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
        }

        // The wordmark, in the gold the app uses for its name everywhere else.
        val wordmark = TextView(this).apply {
            text = "الندى"
            setTextColor(GOLD)
            typeface = amiri
            textSize = 26f
            gravity = Gravity.CENTER
            includeFontPadding = false
        }

        // The banner itself: the app's panel gradient, its hairline, its corner.
        val banner = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(16), dp(10), dp(16), dp(10))
            layoutDirection = if (isAr) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
            background = GradientDrawable().apply {
                orientation = GradientDrawable.Orientation.TOP_BOTTOM
                colors = intArrayOf(PANEL_TOP, PANEL_BOTTOM)
                cornerRadius = px(26f)
                setStroke(dp(1).coerceAtLeast(1), HAIRLINE)
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                bannerHeight
            )
        }

        // The app's mark, held in a gold-framed medallion.
        val medallion = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(medallionSize, medallionSize)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0x12E3C08A)
                setStroke(dp(1).coerceAtLeast(1), 0x4DE3C08A)
            }
        }
        val markRes = resources.getIdentifier(
            "ic_notification",
            "drawable",
            packageName
        )
        if (markRes != 0) {
            val mark = ImageView(this).apply {
                setImageResource(markRes)
                setColorFilter(GOLD_LIGHT, PorterDuff.Mode.SRC_IN)
                layoutParams = FrameLayout.LayoutParams(
                    (medallionSize * 0.46f).toInt(),
                    (medallionSize * 0.46f).toInt(),
                    Gravity.CENTER
                )
            }
            medallion.addView(mark)
        }

        val call = TextView(this).apply {
            text = callText
            setTextColor(GOLD_MID)
            typeface = sans
            textSize = 10f
            letterSpacing = 0.08f
            gravity = Gravity.CENTER
            includeFontPadding = false
        }

        val name = TextView(this).apply {
            text = bannerText
            setTextColor(GOLD_LIGHT)
            typeface = kufiBold
            textSize = 18f
            gravity = Gravity.CENTER
            includeFontPadding = false
            maxLines = 2
            setLineSpacing(0f, 1.25f)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                setAutoSizeTextTypeUniformWithConfiguration(
                    13,
                    18,
                    1,
                    TypedValue.COMPLEX_UNIT_SP
                )
            } else {
                textSize = 16f
            }
        }

        val clock = TextView(this).apply {
            text = currentTimeStr
            setTextColor(GOLD)
            typeface = sans
            textSize = 12.5f
            gravity = Gravity.CENTER
            includeFontPadding = false
            textDirection = View.TEXT_DIRECTION_LTR
        }

        val texts = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            )
        }
        texts.addView(call)
        texts.addView(gapV(dp(6)))
        texts.addView(name)
        texts.addView(gapV(dp(4)))
        texts.addView(clock)

        banner.addView(medallion)
        banner.addView(gapH(dp(12)))
        banner.addView(texts)

        val stop = TextView(this).apply {
            text = stopButtonText
            setTextColor(GROUND)
            typeface = kufiBold
            textSize = 14.5f
            gravity = Gravity.CENTER
            includeFontPadding = false
            background = GradientDrawable().apply {
                setColor(GOLD)
                cornerRadius = px(16f)
            }
            isClickable = true
            isFocusable = true
            layoutParams = LinearLayout.LayoutParams(0, dp(44), 3f)
            setOnClickListener {
                AdhanBroadcastReceiver.stop(this@AdhanLockscreenActivity)
                finish()
            }
        }

        val openApp = TextView(this).apply {
            text = openAppButtonText
            setTextColor(TEXT_SECONDARY)
            typeface = kufi
            textSize = 12f
            gravity = Gravity.CENTER
            includeFontPadding = false
            background = GradientDrawable().apply {
                setColor(0x00000000)
                cornerRadius = px(16f)
                setStroke(dp(1).coerceAtLeast(1), HAIRLINE)
            }
            isClickable = true
            isFocusable = true
            layoutParams = LinearLayout.LayoutParams(0, dp(44), 2f)
            setOnClickListener {
                AdhanBroadcastReceiver.stop(this@AdhanLockscreenActivity)
                val launchIntent = this@AdhanLockscreenActivity.packageManager
                    .getLaunchIntentForPackage(this@AdhanLockscreenActivity.packageName)
                    ?.apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    }
                if (launchIntent != null) {
                    startActivity(launchIntent)
                }
                finish()
            }
        }

        val buttons = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutDirection = if (isAr) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }
        buttons.addView(stop)
        buttons.addView(gapH(dp(10)))
        buttons.addView(openApp)

        column.addView(weightSpacer())
        column.addView(wordmark)
        column.addView(gapV(dp(16)))
        column.addView(banner)
        column.addView(gapV(dp(14)))
        column.addView(buttons)
        column.addView(weightSpacer())

        root.addView(
            column,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )
        setContentView(root)
    }

    override fun onResume() {
        super.onResume()
        // From here the adhan is on screen, so the side button may stop it. The
        // flag is cleared only when this screen goes away for good: a display
        // going off pauses the activity first, and the screen-off broadcast
        // arrives after that, so clearing it on pause would lose the press.
        wasShown = true
        handler.removeCallbacks(adhanEnded)
        handler.post(adhanEnded)
    }

    override fun onPause() {
        handler.removeCallbacks(adhanEnded)
        super.onPause()
    }

    override fun onDestroy() {
        handler.removeCallbacks(adhanEnded)
        wasShown = false
        super.onDestroy()
    }
}
