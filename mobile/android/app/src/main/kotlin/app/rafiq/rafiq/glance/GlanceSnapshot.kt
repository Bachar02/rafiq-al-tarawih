package app.rafiq.rafiq.glance

import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

/**
 * What the app hands the home-screen widget: schema v1, documented in
 * mobile/test/golden/glance/README.md (PLAN.md §45.1). Every rule is decided
 * in Dart; this side only picks today's entry and the next prayer by the
 * clock. Plain Kotlin and org.json, so the JVM test reads the same fixtures
 * the Dart test writes.
 */
data class GlanceSnapshot(
    val made: Long,
    val locale: String,
    val rtl: Boolean,
    val place: String?,
    val text: Text,
    val idle: Idle,
    val days: List<Day>,
) {
    data class Text(val title: String, val week: String, val khatm: String, val setPlace: String)

    data class Idle(val title: String, val detail: String)

    data class Ring(val read: Int, val target: Int, val center: String, val caption: String, val done: Boolean) {
        /** How full the ring is, 0–1; 0 without a goal (no ring is drawn). */
        val fill: Float get() = if (target <= 0) 0f else (read.toFloat() / target).coerceIn(0f, 1f)
    }

    data class Bars(val pages: List<Int>, val levels: List<Int>, val labels: List<String>, val goal: Int) {
        /** The value a full-height bar stands for. */
        val top: Int get() = maxOf(goal, pages.maxOrNull() ?: 0, 1)
    }

    data class Grid(val weeks: Int, val levels: List<Int>, val today: Int)

    /** A bar of [read] of [total]: the khatm, or Taraweeh's juz. */
    data class Meter(val read: Int, val total: Int, val text: String, val detail: String?) {
        val fill: Float get() = if (total <= 0) 0f else (read.toFloat() / total).coerceIn(0f, 1f)
    }

    data class Prayer(val name: String, val at: Long, val time: String, val next: String)

    data class Day(
        val date: LocalDate,
        val ring: Ring,
        val run: String,
        val bars: Bars,
        val grid: Grid,
        val khatm: Meter?,
        val taraweeh: Meter?,
        val prayers: List<Prayer>?,
        val resume: String,
        val say: String,
    )

    /** The entry for [date], or null: the idle face. */
    fun entryFor(date: LocalDate): Day? = days.firstOrNull { it.date == date }

    /**
     * The next prayer at [nowMillis] on [date]: the first of that day still
     * to come, else the next day's first; null past the last day.
     */
    fun nextPrayer(nowMillis: Long, date: LocalDate): Prayer? = upcomingPrayers(nowMillis, date).firstOrNull()

    /**
     * The prayers still to come: [date]'s, then the next entry's (PLAN.md §47.4). The first is the next prayer,
     * the second the one after it (after Isha: tomorrow's Fajr, then Dhuhr). As Dart's `upcomingPrayers`.
     */
    fun upcomingPrayers(nowMillis: Long, date: LocalDate): List<Prayer> =
        ((entryFor(date)?.prayers ?: emptyList()) + (entryFor(date.plusDays(1))?.prayers ?: emptyList()))
            .filter { it.at > nowMillis }

    /** When the widget must be drawn again: the next prayer or the next midnight, whichever comes first. */
    fun nextBoundary(nowMillis: Long, zone: ZoneId): Long {
        val today = Instant.ofEpochMilli(nowMillis).atZone(zone).toLocalDate()
        val midnight = today.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
        val prayer = nextPrayer(nowMillis, today)?.at ?: Long.MAX_VALUE
        return minOf(midnight, prayer)
    }

    companion object {
        const val VERSION = 1

        /** Null unless [json] is a readable v1 snapshot. */
        fun parse(json: String?): GlanceSnapshot? {
            if (json.isNullOrBlank()) return null
            return try {
                val o = JSONObject(json)
                if (o.optInt("v", -1) != VERSION) return null
                val text = o.getJSONObject("text")
                val idle = o.getJSONObject("idle")
                val days = o.getJSONArray("days")
                GlanceSnapshot(
                    made = o.getLong("made"),
                    locale = o.getString("locale"),
                    rtl = o.getString("dir") == "rtl",
                    place = o.stringOrNull("place"),
                    text = Text(
                        title = text.getString("title"),
                        week = text.getString("week"),
                        khatm = text.getString("khatm"),
                        setPlace = text.getString("setPlace"),
                    ),
                    idle = Idle(idle.getString("title"), idle.getString("detail")),
                    days = (0 until days.length()).map { day(days.getJSONObject(it)) },
                )
            } catch (e: Exception) {
                null
            }
        }

        private fun day(o: JSONObject): Day {
            val ring = o.getJSONObject("ring")
            val bars = o.getJSONObject("bars")
            val grid = o.getJSONObject("grid")
            return Day(
                date = LocalDate.parse(o.getString("date")),
                ring = Ring(
                    read = ring.getInt("read"),
                    target = ring.getInt("target"),
                    center = ring.getString("center"),
                    caption = ring.getString("caption"),
                    done = ring.getBoolean("done"),
                ),
                run = o.getString("run"),
                bars = Bars(
                    pages = bars.getJSONArray("pages").ints(),
                    levels = bars.getJSONArray("levels").ints(),
                    labels = bars.getJSONArray("labels").strings(),
                    goal = bars.getInt("goal"),
                ),
                grid = Grid(grid.getInt("weeks"), grid.getJSONArray("levels").ints(), grid.getInt("today")),
                khatm = o.objectOrNull("khatm")?.let {
                    Meter(it.getInt("read"), it.getInt("total"), it.getString("text"), it.stringOrNull("detail"))
                },
                taraweeh = o.objectOrNull("taraweeh")?.let {
                    Meter(it.getInt("juz"), it.getInt("of"), it.getString("text"), null)
                },
                prayers = o.arrayOrNull("prayers")?.let { a ->
                    (0 until a.length()).map {
                        val p = a.getJSONObject(it)
                        Prayer(p.getString("name"), p.getLong("at"), p.getString("time"), p.getString("next"))
                    }
                },
                resume = o.getString("continue"),
                say = o.getString("say"),
            )
        }

        private fun JSONObject.stringOrNull(key: String): String? = if (isNull(key)) null else getString(key)

        private fun JSONObject.objectOrNull(key: String): JSONObject? = if (isNull(key)) null else getJSONObject(key)

        private fun JSONObject.arrayOrNull(key: String): JSONArray? = if (isNull(key)) null else getJSONArray(key)

        private fun JSONArray.ints(): List<Int> = (0 until length()).map { getInt(it) }

        private fun JSONArray.strings(): List<String> = (0 until length()).map { getString(it) }
    }
}
