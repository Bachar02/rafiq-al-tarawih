package app.rafiq.rafiq.glance

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.text.SpannableString
import android.text.Spanned
import android.text.style.StyleSpan
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import app.rafiq.rafiq.MainActivity
import app.rafiq.rafiq.R
import java.time.LocalDate
import java.time.ZoneId

/**
 * The home-screen widget (PLAN.md §45): today's ring, the week, the weeks,
 * the khatm, the day's prayer times, Taraweeh in Ramadan. It draws the
 * snapshot the app last sent and decides nothing but which day's entry is
 * today's, which prayer is next, and when to draw again. No sound, no
 * notification; its taps open the app with `glance:*`, never logged as a
 * notification's.
 *
 * Disabled with `glance_enabled` (res/values/bools.xml), it leaves the picker.
 */
class RafiqGlance : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        GlanceWidgets.draw(context, manager, ids)
        GlanceClock.arm(context)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        GlanceWidgets.draw(context, manager, intArrayOf(id))
    }

    override fun onDisabled(context: Context) {
        GlanceClock.cancel(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == GlanceClock.ACTION_TICK) {
            GlanceWidgets.drawAll(context)
            GlanceClock.arm(context)
        } else {
            super.onReceive(context, intent)
        }
    }
}

/** The snapshot, kept apart from the user's data: derived, rebuilt by the app, never in a backup. */
object GlanceStore {
    private const val FILE = "rafiq_glance"
    private const val KEY = "snapshot"

    fun save(context: Context, json: String) {
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit().putString(KEY, json).apply()
    }

    fun load(context: Context): GlanceSnapshot? =
        GlanceSnapshot.parse(context.getSharedPreferences(FILE, Context.MODE_PRIVATE).getString(KEY, null))
}

/**
 * One alarm at a time, never waking the phone (RTC, a 10-minute window): the
 * widget is drawn again at the next prayer or midnight, whichever comes first,
 * when the phone is next awake. Its whole share of the app's alarm budget is 1.
 */
object GlanceClock {
    const val ACTION_TICK = "app.rafiq.rafiq.glance.TICK"
    private const val REQUEST = 4401
    private const val WINDOW = 10 * 60_000L

    private fun intent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        REQUEST,
        Intent(context, RafiqGlance::class.java).setAction(ACTION_TICK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun arm(context: Context) {
        val app = context.applicationContext
        if (!GlanceWidgets.placed(app)) return cancel(app)
        val now = System.currentTimeMillis()
        val zone = ZoneId.systemDefault()
        val next = GlanceStore.load(app)?.nextBoundary(now, zone)
            ?: LocalDate.now(zone).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
        val alarms = app.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        // A little after the boundary, so "today" and "next" have turned; within
        // 10 minutes of it (plain set() may wait an hour), still never waking
        // the phone and needing no exact-alarm permission.
        alarms.setWindow(AlarmManager.RTC, next + 30_000, WINDOW, intent(app))
    }

    fun cancel(context: Context) {
        val alarms = context.applicationContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarms.cancel(intent(context.applicationContext))
    }

    /** After a restart: the alarm was lost with it. */
    fun rearm(context: Context) {
        try {
            if (GlanceWidgets.placed(context)) arm(context)
        } catch (e: Exception) {
            // The widget is drawn again when the app next opens.
        }
    }
}

/** Builds the widget's views from the snapshot. */
object GlanceWidgets {
    /** What a tap opens: `chart`, `read` or `prayer` (Dart receives `glance:<what>`). */
    const val EXTRA_TAP = "app.rafiq.rafiq.GLANCE"

    // The three sizes (dp): 2×2, 4×2, 4×4 and up.
    private val SMALL = 110f to 110f
    private val MEDIUM = 250f to 110f
    private val LARGE = 250f to 280f

    private fun ids(context: Context): IntArray = try {
        AppWidgetManager.getInstance(context).getAppWidgetIds(ComponentName(context, RafiqGlance::class.java))
    } catch (e: Exception) {
        IntArray(0)
    }

    fun placed(context: Context): Boolean = ids(context).isNotEmpty()

    fun drawAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        draw(context, manager, ids(context))
    }

    fun draw(context: Context, manager: AppWidgetManager, ids: IntArray) {
        if (ids.isEmpty()) return
        val snapshot = GlanceStore.load(context)
        for (id in ids) {
            try {
                manager.updateAppWidget(id, views(context, snapshot, manager.getAppWidgetOptions(id)))
            } catch (e: Exception) {
                // One widget that cannot be drawn leaves the others.
            }
        }
    }

    private fun tap(context: Context, what: String, request: Int): PendingIntent = PendingIntent.getActivity(
        context,
        request,
        Intent(context, MainActivity::class.java)
            .setAction("$EXTRA_TAP.$what")
            .putExtra(EXTRA_TAP, what)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun views(context: Context, snapshot: GlanceSnapshot?, options: Bundle?): RemoteViews {
        val now = System.currentTimeMillis()
        val today = LocalDate.now()
        val day = snapshot?.entryFor(today) ?: return idle(context, snapshot)
        val (w, h) = size(options)
        val renderer = GlanceRenderer(context)
        val build = { kind: Int, width: Float, height: Float ->
            layout(context, renderer, snapshot, day, today, now, kind, width, height)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return RemoteViews(
                mapOf(
                    SizeF(SMALL.first, SMALL.second) to build(R.layout.glance_small, w, h),
                    SizeF(MEDIUM.first, MEDIUM.second) to build(R.layout.glance_medium, maxOf(w, MEDIUM.first), h),
                    SizeF(LARGE.first, LARGE.second) to
                        build(R.layout.glance_large, maxOf(w, LARGE.first), maxOf(h, LARGE.second)),
                ),
            )
        }
        val kind = when {
            w >= MEDIUM.first && h >= LARGE.second -> R.layout.glance_large
            w >= MEDIUM.first -> R.layout.glance_medium
            else -> R.layout.glance_small
        }
        return build(kind, w, h)
    }

    /** The widget's size in dp, as the launcher reports it (portrait width, portrait height). */
    private fun size(options: Bundle?): Pair<Float, Float> {
        val w = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0
        val h = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) ?: 0
        return (if (w > 0) w.toFloat() else MEDIUM.first + 70f) to (if (h > 0) h.toFloat() else 170f)
    }

    private fun idle(context: Context, snapshot: GlanceSnapshot?): RemoteViews =
        RemoteViews(context.packageName, R.layout.glance_idle).apply {
            if (snapshot != null) {
                setTextViewText(R.id.idle_title, snapshot.idle.title)
                setTextViewText(R.id.idle_detail, snapshot.idle.detail)
                setInt(android.R.id.background, "setLayoutDirection", direction(snapshot))
            } else {
                setViewVisibility(R.id.idle_detail, View.GONE)
            }
            setOnClickPendingIntent(android.R.id.background, tap(context, "read", 2))
        }

    private fun direction(snapshot: GlanceSnapshot) =
        if (snapshot.rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR

    private fun layout(
        context: Context,
        renderer: GlanceRenderer,
        snapshot: GlanceSnapshot,
        day: GlanceSnapshot.Day,
        today: LocalDate,
        now: Long,
        kind: Int,
        w: Float,
        h: Float,
    ): RemoteViews = RemoteViews(context.packageName, kind).apply {
        val rtl = snapshot.rtl
        val root = android.R.id.background
        setInt(root, "setLayoutDirection", direction(snapshot))
        setContentDescription(root, day.say)
        val chart = tap(context, "chart", 1)
        setOnClickPendingIntent(root, chart)

        // Today's ring.
        val ringSize = if (kind == R.layout.glance_small) 96f else 104f
        val ring = renderer.ring(day.ring, ringSize)
        setImageViewBitmap(R.id.ring_hair, ring.hairline)
        setImageViewBitmap(R.id.ring_ink, ring.ink)
        setTextViewText(R.id.ring_center, day.ring.center)
        setTextViewText(R.id.ring_caption, day.ring.caption)
        setViewVisibility(R.id.ring_caption, if (day.ring.caption.isEmpty()) View.GONE else View.VISIBLE)
        setViewVisibility(R.id.ring_check, if (day.ring.done) View.VISIBLE else View.GONE)
        setTextViewText(R.id.run, day.run)
        val prayer = tap(context, "prayer", 3)
        val upcoming = snapshot.upcomingPrayers(now, today)
        val next = upcoming.firstOrNull()
        if (kind == R.layout.glance_small) {
            // The next prayer under the ring, in place of the run (PLAN.md §47.4).
            setViewVisibility(R.id.run, if (next == null) View.VISIBLE else View.GONE)
            setViewVisibility(R.id.next, if (next == null) View.GONE else View.VISIBLE)
            if (next != null) {
                setTextViewText(R.id.next, emphasis("${next.name} ${next.time}", true))
                setOnClickPendingIntent(R.id.next, prayer)
            }
            return@apply
        }

        // The week, beside the ring.
        val content = w - 32f
        val barsW = content - 104f - 16f
        val barsH = if (kind == R.layout.glance_medium) h - 104f else 64f
        val bars = renderer.bars(day.bars, barsW, barsH.coerceIn(40f, 120f), rtl)
        setImageViewBitmap(R.id.bars_hair, bars.hairline)
        setImageViewBitmap(R.id.bars_ink, bars.ink)
        bars.secondary?.let { setImageViewBitmap(R.id.bars_sec, it) }
        setOnClickPendingIntent(R.id.bars_box, chart)
        setOnClickPendingIntent(R.id.ring_box, chart)
        setTextViewText(R.id.resume, day.resume)
        setOnClickPendingIntent(R.id.resume, tap(context, "read", 2))
        if (kind == R.layout.glance_medium) {
            // The next prayer in ink and bold, the one after it quieter; no countdown (PLAN.md §47.4).
            setTextViewText(R.id.next, if (next == null) snapshot.text.setPlace else emphasis("${next.name} ${next.time}", true))
            setColour(context, R.id.next, if (next == null) R.color.glance_ink_secondary else R.color.glance_ink)
            val after = upcoming.getOrNull(1)
            setViewVisibility(R.id.next_after, if (after == null) View.GONE else View.VISIBLE)
            setTextViewText(R.id.next_after, if (after == null) "" else "·   ${after.name} ${after.time}")
            setOnClickPendingIntent(R.id.prayer_row, prayer)
            return@apply
        }

        // The large widget: the weeks, the khatm, Taraweeh, the five prayers.
        setTextViewText(R.id.title, snapshot.text.title)
        setTextViewText(R.id.place, snapshot.place ?: "")
        setViewVisibility(R.id.place, if (snapshot.place == null) View.GONE else View.VISIBLE)
        val grid = renderer.grid(day.grid, content, rtl)
        setImageViewBitmap(R.id.grid_hair, grid.hairline)
        setImageViewBitmap(R.id.grid_ink, grid.ink)
        setOnClickPendingIntent(R.id.grid_box, chart)

        val khatm = day.khatm
        setViewVisibility(R.id.khatm, if (khatm == null) View.GONE else View.VISIBLE)
        if (khatm != null) {
            setTextViewText(R.id.khatm_label, snapshot.text.khatm)
            setTextViewText(R.id.khatm_text, khatm.text)
            setTextViewText(R.id.khatm_detail, khatm.detail ?: "")
            val bar = renderer.meter(khatm.fill, content, rtl)
            setImageViewBitmap(R.id.khatm_hair, bar.hairline)
            setImageViewBitmap(R.id.khatm_ink, bar.ink)
            setOnClickPendingIntent(R.id.khatm, chart)
        }

        val taraweeh = day.taraweeh
        setViewVisibility(R.id.tara, if (taraweeh == null) View.GONE else View.VISIBLE)
        if (taraweeh != null) {
            setTextViewText(R.id.tara_text, taraweeh.text)
            val bar = renderer.meter(taraweeh.fill, content, rtl)
            setImageViewBitmap(R.id.tara_hair, bar.hairline)
            setImageViewBitmap(R.id.tara_ink, bar.ink)
        }

        val prayers = day.prayers
        setViewVisibility(R.id.prayers, if (prayers == null) View.GONE else View.VISIBLE)
        setViewVisibility(R.id.set_place, if (prayers == null) View.VISIBLE else View.GONE)
        setTextViewText(R.id.set_place, snapshot.text.setPlace)
        setOnClickPendingIntent(R.id.set_place, prayer)
        setOnClickPendingIntent(R.id.prayers, prayer)
        if (prayers != null) {
            val names = intArrayOf(R.id.p0_name, R.id.p1_name, R.id.p2_name, R.id.p3_name, R.id.p4_name)
            val times = intArrayOf(R.id.p0_time, R.id.p1_time, R.id.p2_time, R.id.p3_time, R.id.p4_time)
            for (i in names.indices) {
                val p = prayers.getOrNull(i)
                val isNext = p != null && p == next
                setTextViewText(names[i], emphasis(p?.name ?: "", isNext))
                setTextViewText(times[i], emphasis(p?.time ?: "", isNext))
                val colour = if (isNext) R.color.glance_ink else R.color.glance_ink_secondary
                setColour(context, names[i], colour)
                setColour(context, times[i], colour)
            }
        }
    }

    /** A text's colour by resource: on Android 12+ resolved by the launcher, so it follows the phone's dark mode. */
    private fun RemoteViews.setColour(context: Context, id: Int, colour: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            setColorStateList(id, "setTextColor", colour)
        } else {
            setTextColor(id, context.getColor(colour))
        }
    }

    /** The next prayer stands out by weight as well as colour. */
    private fun emphasis(text: String, on: Boolean): CharSequence {
        if (!on || text.isEmpty()) return text
        return SpannableString(text).apply {
            setSpan(StyleSpan(Typeface.BOLD), 0, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
    }
}
