package app.rafiq.rafiq

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.os.Build
import android.os.SystemClock
import android.text.SpannableString
import android.text.Spanned
import android.text.style.StyleSpan
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * The prayer times in the notification bar (PLAN.md §53.3), on the Android side.
 *
 * Dart sends a month of days ([PrayerBarPlan], from
 * lib/features/prayer/prayer_bar.dart): each day's five prayers, their names
 * and times already written in the interface language. The phone follows it
 * by itself: one quiet notification in the shade with the day of the next
 * prayer, that prayer marked and the time left to it counting down (a
 * [android.widget.Chronometer], drawn by the system: nothing of ours runs
 * between two prayers). One alarm at a time moves it on at each prayer, and
 * [PrayerBarReceiver] brings it back after a restart, an app update or a
 * change of the clock. Past the last day it goes away until the app is
 * opened again.
 */
data class PrayerBarTime(val name: String, val at: Long, val time: String)

data class PrayerBarPlan(
    val place: String,
    val rtl: Boolean,
    val channel: String,
    val days: List<List<PrayerBarTime>>,
) {
    /** The next prayer after [now], with its day; null past the last day. */
    fun next(now: Long): Pair<List<PrayerBarTime>, Int>? {
        for (day in days) {
            val i = day.indexOfFirst { it.at > now }
            if (i >= 0) return day to i
        }
        return null
    }

    companion object {
        const val VERSION = 1

        /** Null unless [o] is a readable v1 plan. */
        fun fromJson(o: JSONObject): PrayerBarPlan? {
            if (o.optInt("v", -1) != VERSION) return null
            val days = o.getJSONArray("days")
            return PrayerBarPlan(
                place = o.getString("place"),
                rtl = o.optBoolean("rtl", false),
                channel = o.getString("channel"),
                days = (0 until days.length()).map { d ->
                    val day = days.getJSONArray(d)
                    (0 until day.length()).map {
                        val p = day.getJSONObject(it)
                        PrayerBarTime(p.getString("name"), p.getLong("at"), p.getString("time"))
                    }
                },
            )
        }
    }
}

object PrayerBar {
    private const val TAG = "RafiqPrayerBar"
    private const val PREFS = "rafiq_prayer_bar"
    private const val KEY_PLAN = "plan"
    const val ACTION_REFRESH = "app.rafiq.rafiq.PRAYER_BAR"

    private const val CHANNEL = "prayer_bar"

    /** lib/services/notification_ids.dart, `prayerBarId`. */
    const val ID = 3400

    /** What a tap opens in the app: the prayer times (Dart's `adhanPayload`). */
    private const val OPEN = "prayer"

    /** A little after the prayer, so it counts as passed. */
    private const val AFTER_MS = 500L

    /** Without exact alarms, Android's shortest window. */
    private const val WINDOW_MS = 10 * 60_000L

    private val COLUMNS = intArrayOf(R.id.bar_col_0, R.id.bar_col_1, R.id.bar_col_2, R.id.bar_col_3, R.id.bar_col_4)
    private val NAMES = intArrayOf(R.id.bar_name_0, R.id.bar_name_1, R.id.bar_name_2, R.id.bar_name_3, R.id.bar_name_4)
    private val TIMES = intArrayOf(R.id.bar_time_0, R.id.bar_time_1, R.id.bar_time_2, R.id.bar_time_3, R.id.bar_time_4)
    private val PASSED = intArrayOf(R.id.bar_past_0, R.id.bar_past_1, R.id.bar_past_2, R.id.bar_past_3, R.id.bar_past_4)

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Follows [plan] from now on (null: the bar goes away). [plan] as the method channel brings it. */
    fun replace(context: Context, plan: Map<*, *>?) {
        val edit = prefs(context).edit()
        if (plan == null) edit.remove(KEY_PLAN) else edit.putString(KEY_PLAN, JSONObject(plan).toString())
        edit.apply()
        refresh(context)
    }

    private fun plan(context: Context): PrayerBarPlan? {
        val raw = prefs(context).getString(KEY_PLAN, null) ?: return null
        return try {
            PrayerBarPlan.fromJson(JSONObject(raw))
        } catch (e: Exception) {
            Log.w(TAG, "unreadable plan", e)
            null
        }
    }

    /** Draws the bar as of now and sets the alarm for the next prayer; or takes it away. Never throws. */
    fun refresh(context: Context) {
        try {
            val app = context.applicationContext
            val plan = plan(app)
            val now = System.currentTimeMillis()
            val next = plan?.next(now)
            if (plan == null || next == null) return clear(app)
            val exact = canExact(app)
            post(app, plan, next.first, next.second, now, exact)
            arm(app, next.first[next.second].at, exact)
        } catch (e: Exception) {
            Log.w(TAG, "refresh failed", e)
        }
    }

    private fun clear(context: Context) {
        alarms(context)?.cancel(alarm(context))
        context.getSystemService(NotificationManager::class.java)?.cancel(ID)
    }

    private fun alarms(context: Context) = context.getSystemService(AlarmManager::class.java)

    private fun canExact(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms(context)?.canScheduleExactAlarms() == true

    private fun alarm(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        ID,
        Intent(context, PrayerBarReceiver::class.java).setAction(ACTION_REFRESH),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    /**
     * At the prayer: on the minute where Android allows it, else within its
     * shortest window. Never waking the phone: asleep, nobody is looking, and
     * the alarm comes as soon as the screen is on.
     */
    private fun arm(context: Context, at: Long, exact: Boolean) {
        val manager = alarms(context) ?: return
        val pending = alarm(context)
        manager.cancel(pending)
        try {
            if (exact) {
                manager.setExact(AlarmManager.RTC, at + AFTER_MS, pending)
            } else {
                manager.setWindow(AlarmManager.RTC, at + AFTER_MS, WINDOW_MS, pending)
            }
        } catch (e: SecurityException) {
            manager.setWindow(AlarmManager.RTC, at + AFTER_MS, WINDOW_MS, pending)
        }
    }

    private fun post(context: Context, plan: PrayerBarPlan, day: List<PrayerBarTime>, next: Int, now: Long, exact: Boolean) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Created, or renamed in the interface language. Low: in the
            // shade and the status bar, never a sound or a pop-up.
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, plan.channel, NotificationManager.IMPORTANCE_LOW).apply {
                    setShowBadge(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                },
            )
        }
        val coming = day[next]
        val open = PendingIntent.getActivity(
            context,
            ID,
            Intent(context, MainActivity::class.java)
                .putExtra(DhikrNotification.EXTRA_OPEN, OPEN)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_LOW)
        }
        builder
            .setSmallIcon(R.drawable.ic_stat_rafiq)
            .setSubText(plan.place)
            // What a screen reader and a phone that hides custom views read.
            .setContentTitle("${coming.name} · ${coming.time}")
            .setContentText(day.joinToString("   ") { "${it.name} ${it.time}" })
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(small(context, plan, coming, now))
            .setCustomBigContentView(big(context, plan, day, next, now))
            .setCategory(Notification.CATEGORY_STATUS)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setLocalOnly(true)
            .setContentIntent(open)
        // Without exact alarms the next drawing may come minutes late: the
        // bar leaves at the prayer rather than count past it.
        if (!exact && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) builder.setTimeoutAfter(coming.at - now)
        try {
            manager.notify(ID, builder.build())
        } catch (e: SecurityException) {
            Log.w(TAG, "notification refused", e)
        }
    }

    private fun direction(plan: PrayerBarPlan) = if (plan.rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR

    /** The next prayer, its time, and the time left. */
    private fun RemoteViews.top(coming: PrayerBarTime, now: Long) {
        setTextViewText(R.id.bar_next, coming.name)
        setTextViewText(R.id.bar_next_time, coming.time)
        // The chronometer counts on the phone's uptime clock.
        setChronometer(R.id.bar_countdown, SystemClock.elapsedRealtime() + (coming.at - now), null, true)
        setChronometerCountDown(R.id.bar_countdown, true)
    }

    private fun small(context: Context, plan: PrayerBarPlan, coming: PrayerBarTime, now: Long) =
        RemoteViews(context.packageName, R.layout.prayer_bar).apply {
            setInt(R.id.bar_root, "setLayoutDirection", direction(plan))
            top(coming, now)
        }

    /** The top line, then the day's five: the next in bold, those passed in the quieter colour. */
    private fun big(context: Context, plan: PrayerBarPlan, day: List<PrayerBarTime>, next: Int, now: Long) =
        RemoteViews(context.packageName, R.layout.prayer_bar_big).apply {
            setInt(R.id.bar_root, "setLayoutDirection", direction(plan))
            top(day[next], now)
            for (i in COLUMNS.indices) {
                val p = day.getOrNull(i)
                if (p == null) {
                    setViewVisibility(COLUMNS[i], View.GONE)
                    continue
                }
                val passed = p.at <= now
                setTextViewText(NAMES[i], if (i == next) bold(p.name) else p.name)
                setTextViewText(TIMES[i], if (i == next) bold(p.time) else p.time)
                setTextViewText(PASSED[i], p.time)
                setViewVisibility(TIMES[i], if (passed) View.GONE else View.VISIBLE)
                setViewVisibility(PASSED[i], if (passed) View.VISIBLE else View.GONE)
            }
        }

    private fun bold(text: String): CharSequence =
        SpannableString(text).apply { setSpan(StyleSpan(Typeface.BOLD), 0, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE) }
}

/**
 * The bar's alarm at each prayer, and bringing it back when Android forgot
 * it (a restart, an app update) or the clock moved (the time set by hand, a
 * new time zone): the countdown counts on the phone's uptime, so it is
 * drawn again.
 */
class PrayerBarReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        PrayerBar.refresh(context)
    }
}
