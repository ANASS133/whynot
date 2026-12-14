package com.example.whynot

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import org.json.JSONArray
import kotlin.math.max

data class RotatingItem(
    val title: String,
    val text: String,
    val source: String
)

data class QuranItem(
    val ayah: String,
    val source: String
)

object WidgetStore {
    const val PREFS_NAME = "whynot_widget_prefs"
    const val EXTRA_LAUNCH_ACTION = "launch_action"

    private const val KEY_ROTATING_JSON = "rotating_items_json"
    private const val KEY_QURAN_JSON = "quran_items_json"
    private const val KEY_ROTATING_INDEX = "rotating_index"
    private const val KEY_QURAN_INDEX = "quran_index"
    private const val KEY_STREAK_START_MS = "streak_start_ms"
    private const val KEY_PLEDGED_TODAY = "pledged_today"
    private const val KEY_PLEDGE_STREAK = "pledge_streak_count"
    private const val KEY_PINNED_TITLE = "pinned_title"
    private const val KEY_PINNED_BODY = "pinned_body"
    private const val KEY_PINNED_SOURCE = "pinned_source"

    private val fallbackQuran = listOf(
        QuranItem("«أَلَمْ يَعْلَم بِأَنَّ اللَّهَ يَرَىٰ»", "القرآن الكريم · سورة العلق: 14"),
        QuranItem("«وَأَمَّا مَنْ خَافَ مَقَامَ رَبِّهِ وَنَهَى النَّفْسَ عَنِ الْهَوَىٰ * فَإِنَّ الْجَنَّةَ هِيَ الْمَأْوَىٰ»", "القرآن الكريم · سورة النازعات: 40-41"),
        QuranItem("«وَلِمَنْ خَافَ مَقَامَ رَبِّهِ جَنَّتَانِ»", "القرآن الكريم · سورة الرحمن: 46"),
        QuranItem("«يَعْلَمُ خَائِنَةَ الْأَعْيُنِ وَمَا تُخْفِي الصُّدُورُ»", "القرآن الكريم · سورة غافر: 19"),
        QuranItem("«وَلَا تَكُونُوا كَالَّذِينَ نَسُوا اللَّهَ فَأَنسَاهُمْ أَنفُسَهُمْ»", "القرآن الكريم · سورة الحشر: 19"),
        QuranItem("«وَخَافُونِ إِن كُنتُم مُّؤْمِنِينَ»", "القرآن الكريم · سورة آل عمران: 175"),
        QuranItem("«يَوْمَ لَا يَنفَعُ مَالٌ وَلَا بَنُونَ * إِلَّا مَنْ أَتَى اللَّهَ بِقَلْبٍ سَلِيمٍ»", "القرآن الكريم · سورة الشعراء: 88-89"),
        QuranItem("«إِنَّ الَّذِينَ يَخْشَوْنَ رَبَّهُم بِالْغَيْبِ لَهُم مَّغْفِرَةٌ وَأَجْرٌ كَبِيرٌ»", "القرآن الكريم · سورة الملك: 12"),
        QuranItem("«وَلَا تُطِعْ مَنْ أَغْفَلْنَا قَلْبَهُ عَن ذِكْرِنَا وَاتَّبَعَ هَوَاهُ وَكَانَ أَمْرُهُ فُرُطًا»", "القرآن الكريم · سورة الكهف: 28"),
        QuranItem("«وَجَاءَتْ سَكْرَةُ الْمَوْتِ بِالْحَقِّ ذَٰلِكَ مَا كُنتَ مِنْهُ تَحِيدُ»", "القرآن الكريم · سورة ق: 19"),
        QuranItem("«اقْرَأْ كِتَابَكَ كَفَىٰ بِنَفْسِكَ الْيَوْمَ عَلَيْكَ حَسِيبًا»", "القرآن الكريم · سورة الإسراء: 14"),
        QuranItem("«وَذَرُوا ظَاهِرَ الْإِثْمِ وَبَاطِنَهُ»", "القرآن الكريم · سورة الأنعام: 120"),
        QuranItem("«وَلَا تَتَّبِعِ الْهَوَىٰ فَيُضِلَّكَ عَن سَبِيلِ اللَّهِ»", "القرآن الكريم · سورة ص: 26"),
        QuranItem("«قَدْ أَفْلَحَ مَن زَكَّاهَا * وَقَدْ خَابَ مَن دَسَّاهَا»", "القرآن الكريم · سورة الشمس: 9-10"),
        QuranItem("«وَمَا أَدْرَاكَ مَا سَقَرُ * لَا تُبْقِي وَلَا تَذَرُ * لَوَّاحَةٌ لِّلْبَشَرِ»", "القرآن الكريم · سورة المدثر: 27-29")
    )

    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun saveSyncData(
        context: Context,
        rotatingItemsJson: String,
        quranItemsJson: String,
        streakStartMs: Long,
        pledgedToday: Boolean,
        pledgeStreakCount: Int,
        pinnedTitle: String,
        pinnedBody: String,
        pinnedSource: String
    ) {
        prefs(context).edit()
            .putString(KEY_ROTATING_JSON, rotatingItemsJson)
            .putString(KEY_QURAN_JSON, quranItemsJson)
            .putLong(KEY_STREAK_START_MS, streakStartMs)
            .putBoolean(KEY_PLEDGED_TODAY, pledgedToday)
            .putInt(KEY_PLEDGE_STREAK, pledgeStreakCount)
            .putString(KEY_PINNED_TITLE, pinnedTitle)
            .putString(KEY_PINNED_BODY, pinnedBody)
            .putString(KEY_PINNED_SOURCE, pinnedSource)
            .apply()
    }

    fun getRotatingItems(context: Context): List<RotatingItem> {
        val raw = prefs(context).getString(KEY_ROTATING_JSON, null)
        if (!raw.isNullOrBlank()) {
            try {
                val arr = JSONArray(raw)
                val out = ArrayList<RotatingItem>(arr.length())
                for (i in 0 until arr.length()) {
                    val obj = arr.getJSONObject(i)
                    val title = obj.optString("title")
                    val text = obj.optString("text")
                    val source = obj.optString("source")
                    if (text.isNotBlank()) {
                        out.add(RotatingItem(title, text, source))
                    }
                }
                if (out.isNotEmpty()) return out
            } catch (_: Exception) {
                // Fall back to built-in Quranic items if JSON is unavailable.
            }
        }
        return fallbackQuran.map { RotatingItem("تذكير قرآني", it.ayah, it.source) }
    }

    fun getQuranItems(context: Context): List<QuranItem> {
        val raw = prefs(context).getString(KEY_QURAN_JSON, null)
        if (!raw.isNullOrBlank()) {
            try {
                val arr = JSONArray(raw)
                val out = ArrayList<QuranItem>(arr.length())
                for (i in 0 until arr.length()) {
                    val obj = arr.getJSONObject(i)
                    val ayah = obj.optString("ayah")
                    val source = obj.optString("source")
                    if (ayah.isNotBlank()) {
                        out.add(QuranItem(ayah, source))
                    }
                }
                if (out.isNotEmpty()) return out
            } catch (_: Exception) {
                // Fall back to built-in Quranic items if JSON is unavailable.
            }
        }
        return fallbackQuran
    }

    fun currentRotatingIndex(context: Context, size: Int, advance: Boolean): Int {
        if (size <= 0) return 0
        val p = prefs(context)
        val curr = p.getInt(KEY_ROTATING_INDEX, 0)
        val next = if (advance) (curr + 1) % size else curr % size
        if (advance) p.edit().putInt(KEY_ROTATING_INDEX, next).apply()
        return next
    }

    fun currentQuranIndex(context: Context, size: Int, advance: Boolean): Int {
        if (size <= 0) return 0
        val p = prefs(context)
        val curr = p.getInt(KEY_QURAN_INDEX, 0)
        val next = if (advance) (curr + 1) % size else curr % size
        if (advance) p.edit().putInt(KEY_QURAN_INDEX, next).apply()
        return next
    }

    fun getDaysClean(context: Context): Int {
        val startMs = prefs(context).getLong(KEY_STREAK_START_MS, 0L)
        if (startMs <= 0L) return 0
        val diffMs = System.currentTimeMillis() - startMs
        return max(0L, diffMs / (24L * 60L * 60L * 1000L)).toInt()
    }

    fun isPledgedToday(context: Context): Boolean =
        prefs(context).getBoolean(KEY_PLEDGED_TODAY, false)

    fun getPinnedTitle(context: Context): String =
        prefs(context).getString(KEY_PINNED_TITLE, "") ?: ""

    fun getPinnedBody(context: Context): String =
        prefs(context).getString(KEY_PINNED_BODY, "") ?: ""

    fun createLaunchPendingIntent(
        context: Context,
        action: String?,
        requestCode: Int
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (!action.isNullOrBlank()) {
                putExtra(EXTRA_LAUNCH_ACTION, action)
            }
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun updateAllWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        DailyVerseWidgetProvider.updateAll(context, manager, advance = false)
        MinimalAyahWidgetProvider.updateAll(context, manager, advance = false)
        EmergencyWidgetProvider.updateAll(context, manager)
        StreakWidgetProvider.updateAll(context, manager)
        PinnedReasonWidgetProvider.updateAll(context, manager)
    }
}
