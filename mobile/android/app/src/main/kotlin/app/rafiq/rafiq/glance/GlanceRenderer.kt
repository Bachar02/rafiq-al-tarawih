package app.rafiq.rafiq.glance

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import app.rafiq.rafiq.R
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Draws the widget's charts as alpha masks: white at the strength the chart
 * asks for, tinted in the layout by `glance_hairline`, `glance_ink` and
 * `glance_ink_secondary`. So the colours (and the phone's dark mode) are
 * the layout's, and this draws only numbers from the snapshot: no rule.
 *
 * The level strengths come from `glance_level_1..4`, the same colours the
 * Dart drift test compares with chart_tokens.dart.
 */
class GlanceRenderer(private val context: Context) {
    /** The masks of one chart: under (hairline), over (ink), and the secondary text. */
    class Layers(val hairline: Bitmap, val ink: Bitmap, val secondary: Bitmap? = null)

    private val metrics = context.resources.displayMetrics

    // Widgets are small: past this the bitmaps only cost memory (RemoteViews caps it).
    private val density = min(metrics.density, MAX_DENSITY)
    private val fontScale = context.resources.configuration.fontScale

    private fun px(dp: Float) = dp * density

    /** Ink's strength for each level (0 is the hairline layer's). */
    private val levelAlpha: List<Int> = listOf(
        R.color.glance_level_0,
        R.color.glance_level_1,
        R.color.glance_level_2,
        R.color.glance_level_3,
        R.color.glance_level_4,
    ).map { Color.alpha(context.getColor(it)) }

    private fun canvas(wDp: Float, hDp: Float): Pair<Bitmap, Canvas> {
        val w = max(1, min(px(wDp), MAX_PX).roundToInt())
        val h = max(1, min(px(hDp), MAX_PX).roundToInt())
        val b = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        return b to Canvas(b)
    }

    private fun paint(alpha: Int = 255) = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        this.alpha = alpha
    }

    /**
     * Today's ring, [sizeDp] across: a track and an arc from twelve o'clock,
     * clockwise, of [GlanceSnapshot.Ring.fill]; closed when done. Nothing
     * without a goal.
     */
    fun ring(ring: GlanceSnapshot.Ring, sizeDp: Float): Layers {
        val (track, t) = canvas(sizeDp, sizeDp)
        val (arc, a) = canvas(sizeDp, sizeDp)
        if (ring.target > 0) {
            val stroke = px(sizeDp) * RING_STROKE
            val inset = stroke / 2 + px(1f)
            val box = RectF(inset, inset, track.width - inset, track.height - inset)
            val p = paint().apply {
                style = Paint.Style.STROKE
                strokeWidth = stroke
                strokeCap = Paint.Cap.ROUND
            }
            t.drawOval(box, p)
            val sweep = if (ring.done) 360f else 360f * ring.fill
            if (sweep >= 360f) {
                a.drawOval(box, p)
            } else if (sweep > 0f) {
                a.drawArc(box, -90f, sweep, false, p)
            }
        }
        return Layers(track, arc)
    }

    /**
     * The last seven days as bars, the entry's day on the inline end (the
     * left in right to left), the goal as a hairline, the narrow weekday
     * names under them.
     */
    fun bars(bars: GlanceSnapshot.Bars, wDp: Float, hDp: Float, rtl: Boolean): Layers {
        val (under, u) = canvas(wDp, hDp)
        val (over, o) = canvas(wDp, hDp)
        val (labels, l) = canvas(wDp, hDp)
        val n = bars.pages.size
        if (n == 0) return Layers(under, over, labels)
        val w = under.width.toFloat()
        val labelSize = px(10f) * fontScale
        val labelRow = labelSize * 1.4f
        val area = under.height - labelRow - px(2f)
        val column = w / n
        val barW = min(column * 0.56f, px(BAR_WIDTH))
        val radius = px(BAR_RADIUS)
        val top = bars.top.toFloat()
        val text = paint().apply {
            textSize = labelSize
            textAlign = Paint.Align.CENTER
            typeface = Typeface.DEFAULT
        }
        val today = Paint(text).apply { typeface = Typeface.DEFAULT_BOLD }
        if (bars.goal > 0 && area > 0) {
            val y = area - area * bars.goal / top
            u.drawRect(0f, y, w, y + max(1f, px(1f)), paint())
        }
        for (i in 0 until n) {
            val slot = if (rtl) n - 1 - i else i
            val cx = column * slot + column / 2
            val pages = bars.pages[i]
            if (pages <= 0) {
                val stub = px(BAR_NONE)
                u.drawRoundRect(RectF(cx - barW / 2, area - stub, cx + barW / 2, area), stub / 2, stub / 2, paint())
            } else {
                val h = min(area, max(px(BAR_MIN), area * pages / top))
                val level = bars.levels.getOrElse(i) { 1 }.coerceIn(1, 4)
                o.drawRoundRect(RectF(cx - barW / 2, area - h, cx + barW / 2, area), radius, radius, paint(levelAlpha[level]))
            }
            val label = bars.labels.getOrNull(i) ?: continue
            val baseline = under.height - labelRow * 0.3f
            // The entry's day in ink and bold, as the app's mocks; the others secondary.
            if (i == n - 1) o.drawText(label, cx, baseline, today) else l.drawText(label, cx, baseline, text)
        }
        return Layers(under, over, labels)
    }

    /**
     * Weeks of days as cells, column by column (the last on the inline end),
     * a day's strength by its level; days after the entry's are not drawn;
     * the entry's day outlined.
     */
    fun grid(grid: GlanceSnapshot.Grid, wDp: Float, rtl: Boolean): Layers {
        val weeks = max(1, grid.weeks)
        val unit = CELL + CELL_GAP
        val natural = weeks * unit - CELL_GAP
        val scale = min(1.5f, wDp / (natural + 4f))
        val cell = CELL * scale
        val gap = CELL_GAP * scale
        val wide = weeks * (cell + gap) - gap + 4f
        val high = 7 * (cell + gap) - gap + 4f
        val (under, u) = canvas(wide, high)
        val (over, o) = canvas(wide, high)
        val r = px(cell / 4)
        val outline = paint().apply {
            style = Paint.Style.STROKE
            strokeWidth = px(CELL_RING)
        }
        for (i in grid.levels.indices) {
            val level = grid.levels[i]
            if (level < 0) continue
            val col = i / 7
            val row = i % 7
            val slot = if (rtl) weeks - 1 - col else col
            val x = px(2f + slot * (cell + gap))
            val y = px(2f + row * (cell + gap))
            val box = RectF(x, y, x + px(cell), y + px(cell))
            if (level == 0) {
                u.drawRoundRect(box, r, r, paint())
            } else {
                o.drawRoundRect(box, r, r, paint(levelAlpha[level.coerceIn(1, 4)]))
            }
            if (i == grid.today) {
                val ring = RectF(box).apply { inset(-px(CELL_RING), -px(CELL_RING)) }
                o.drawRoundRect(ring, r, r, outline)
            }
        }
        return Layers(under, over)
    }

    /** A bar of [fill] (0–1), [wDp] wide: the khatm, Taraweeh's juz. From the inline start. */
    fun meter(fill: Float, wDp: Float, rtl: Boolean): Layers {
        val (under, u) = canvas(wDp, METER)
        val (over, o) = canvas(wDp, METER)
        val h = under.height.toFloat()
        val w = under.width.toFloat()
        val r = h / 2
        u.drawRoundRect(RectF(0f, 0f, w, h), r, r, paint())
        if (fill > 0f) {
            val len = max(h, w * fill.coerceIn(0f, 1f))
            val box = if (rtl) RectF(w - len, 0f, w, h) else RectF(0f, 0f, len, h)
            o.drawRoundRect(box, r, r, paint())
        }
        return Layers(under, over)
    }

    companion object {
        /** As chart_tokens.dart: the ring's stroke as a share of its diameter. */
        const val RING_STROKE = 0.11f
        const val BAR_WIDTH = 16f
        const val BAR_RADIUS = 3f
        const val BAR_MIN = 4f
        const val BAR_NONE = 2f
        const val CELL = 12f
        const val CELL_GAP = 3f
        const val CELL_RING = 1.5f
        const val METER = 6f
        private const val MAX_DENSITY = 2.75f
        private const val MAX_PX = 1400f
    }
}
