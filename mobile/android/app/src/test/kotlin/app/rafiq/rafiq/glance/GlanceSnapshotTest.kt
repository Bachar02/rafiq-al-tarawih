package app.rafiq.rafiq.glance

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.LocalDate
import java.time.ZoneOffset

/**
 * The widget's parser on the fixtures the Dart builder writes
 * (mobile/test/golden/glance/, PLAN.md §45.1): what Android decides, and
 * only that (the entry, the next prayer, the next redraw).
 */
class GlanceSnapshotTest {
    private val folder = File(System.getProperty("glance.fixtures") ?: "../../test/golden/glance")

    private val fixtures: Map<String, String> by lazy {
        val files = folder.listFiles { f -> f.name.endsWith(".json") }.orEmpty()
        assertTrue("no fixtures in ${folder.absolutePath}", files.isNotEmpty())
        files.associate { it.name to it.readText() }
    }

    private fun each(check: (String, GlanceSnapshot, JSONObject) -> Unit) {
        for ((name, json) in fixtures) {
            val snapshot = GlanceSnapshot.parse(json)
            assertNotNull("$name does not parse", snapshot)
            check(name, snapshot!!, JSONObject(json))
        }
    }

    @Test
    fun everyFixtureParsesAsWritten() = each { name, s, o ->
        assertEquals(name, o.getString("locale"), s.locale)
        assertEquals(name, o.getString("dir") == "rtl", s.rtl)
        assertEquals(name, 8, s.days.size)
        val first = o.getJSONArray("days").getJSONObject(0)
        val day = s.days.first()
        assertEquals(name, first.getJSONObject("ring").getString("center"), day.ring.center)
        assertEquals(name, 7, day.bars.pages.size)
        assertEquals(name, 7, day.bars.labels.size)
        assertEquals(name, day.grid.weeks * 7, day.grid.levels.size)
        assertTrue(name, day.grid.levels[day.grid.today] >= 0)
        day.prayers?.let { assertEquals(name, 5, it.size) }
        assertEquals(name, o.isNull("place"), s.place == null)
    }

    @Test
    fun theEntryIsTodaysDateAndNothingOutsideTheDays() = each { name, s, _ ->
        val first = s.days.first().date
        for (i in 0L until 8L) assertEquals(name, first.plusDays(i), s.entryFor(first.plusDays(i))?.date)
        assertNull(name, s.entryFor(first.minusDays(1)))
        assertNull("$name: past the last day, the idle face", s.entryFor(first.plusDays(8)))
    }

    @Test
    fun theNextPrayerByTheClock() = each { name, s, _ ->
        val day = s.days.first()
        val prayers = day.prayers ?: run {
            assertNull(name, s.nextPrayer(0L, day.date))
            return@each
        }
        assertEquals("$name: before Fajr", prayers[0], s.nextPrayer(prayers[0].at - 60_000, day.date))
        assertEquals("$name: between prayers", prayers[2], s.nextPrayer(prayers[1].at + 60_000, day.date))
        assertEquals("$name: at a prayer, the next", prayers[3], s.nextPrayer(prayers[2].at, day.date))
        val tomorrow = s.days[1].prayers!!.first()
        assertEquals("$name: after Isha, tomorrow's Fajr", tomorrow, s.nextPrayer(prayers[4].at + 60_000, day.date))
        val last = s.days.last()
        assertNull("$name: after the last day's Isha", s.nextPrayer(last.prayers!![4].at + 60_000, last.date))
        // The one after it (PLAN.md §47.4).
        assertEquals("$name: after Asr, Maghrib then Isha", prayers.subList(3, 5), s.upcomingPrayers(prayers[2].at + 60_000, day.date).take(2))
        val tomorrowsTwo = s.entryFor(day.date.plusDays(1))!!.prayers!!.take(2)
        assertEquals("$name: after Isha, tomorrow's Fajr then Dhuhr", tomorrowsTwo, s.upcomingPrayers(prayers[4].at + 60_000, day.date).take(2))
    }

    @Test
    fun theNextRedrawIsThePrayerOrMidnight() = each { name, s, _ ->
        val day = s.days.first()
        val midnight = day.date.plusDays(1).atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()
        val noon = day.date.atTime(12, 0).toInstant(ZoneOffset.UTC).toEpochMilli()
        val boundary = s.nextBoundary(noon, ZoneOffset.UTC)
        assertTrue(name, boundary in (noon + 1)..midnight)
        val next = s.nextPrayer(noon, day.date)
        if (next != null && next.at < midnight) assertEquals(name, next.at, boundary) else assertEquals(name, midnight, boundary)
    }

    @Test
    fun ringsBarsAndMetersAreNumbersOnly() = each { name, s, _ ->
        for (day in s.days) {
            assertTrue(name, day.ring.fill in 0f..1f)
            if (day.ring.target == 0) assertEquals(name, 0f, day.ring.fill)
            assertTrue(name, day.bars.top >= 1)
            assertTrue(name, day.bars.levels.all { it in 0..4 })
            assertTrue(name, day.grid.levels.all { it in -1..4 })
            day.khatm?.let { assertTrue(name, it.fill in 0f..1f && it.total == 604) }
            day.taraweeh?.let { assertTrue(name, it.total == 30 && it.read in 1..30) }
        }
    }

    @Test
    fun ramadanCarriesTaraweehAndRightToLeft() {
        val (name, json) = fixtures.entries.first { it.key.startsWith("ar_ramadan") }
        val s = GlanceSnapshot.parse(json)!!
        assertTrue(name, s.rtl)
        assertEquals(name, LocalDate.of(2027, 2, 20), s.days.first().date)
        assertEquals(name, 12, s.days.first().taraweeh!!.read)
    }

    @Test
    fun anotherVersionOrNothingIsTheIdleFace() {
        val json = JSONObject(fixtures.values.first()).put("v", 2).toString()
        assertNull(GlanceSnapshot.parse(json))
        assertNull(GlanceSnapshot.parse("not json"))
        assertNull(GlanceSnapshot.parse(""))
        assertNull(GlanceSnapshot.parse(null))
    }
}
