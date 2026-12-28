package app.rafiq.rafiq

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * The prayer bar's plan as Dart sends it (lib/features/prayer/prayer_bar.dart,
 * `PrayerBarPlan.toMap`), and the one thing Android decides: which prayer is
 * next, and on which day (PLAN.md §53.3).
 */
class PrayerBarPlanTest {
    private fun day(start: Long) = (0 until 5).joinToString(",", "[", "]") {
        """{"name":"P$it","at":${start + it * 1000},"time":"T$it"}"""
    }

    private val json = """{"v":1,"place":"Tunis","rtl":true,"channel":"Prayer times","days":[${day(10_000)},${day(20_000)}]}"""

    private val plan = PrayerBarPlan.fromJson(JSONObject(json))!!

    @Test
    fun readsWhatDartWrites() {
        assertEquals("Tunis", plan.place)
        assertEquals(true, plan.rtl)
        assertEquals("Prayer times", plan.channel)
        assertEquals(2, plan.days.size)
        assertEquals(PrayerBarTime("P2", 12_000, "T2"), plan.days[0][2])
    }

    @Test
    fun theNextPrayerAndItsDay() {
        // Before the first: the first day's first.
        assertEquals(0 to 0, plan.next(0)!!.let { plan.days.indexOf(it.first) to it.second })
        // At a prayer's minute it has passed: the next one.
        assertEquals(0 to 3, plan.next(12_000)!!.let { plan.days.indexOf(it.first) to it.second })
        // After the day's last (Isha): the next day's Fajr.
        assertEquals(1 to 0, plan.next(14_000)!!.let { plan.days.indexOf(it.first) to it.second })
        // Past the last day: nothing, the bar goes away.
        assertNull(plan.next(24_000))
    }

    @Test
    fun anotherVersionIsNotRead() {
        assertNull(PrayerBarPlan.fromJson(JSONObject(json.replace("\"v\":1", "\"v\":2"))))
    }
}
