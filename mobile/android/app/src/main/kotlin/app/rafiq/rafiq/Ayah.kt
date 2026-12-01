package app.rafiq.rafiq

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import kotlin.random.Random

/**
 * "An ayah for you today" (PLAN.md §42, Phase D), on the Android side.
 *
 * Like the dhikr ([DhikrSchedule]), Dart sends a rule ([AyahPlan], from
 * lib/services/reminders.dart) and the phone follows it by itself, one
 * alarm at a time, set again after a restart ([DhikrReceiver]): once a day
 * at a minute drawn for that day between [AyahPlan.fromHour] and
 * [AyahPlan.toHour], out of the prayer times Dart sent, a passage drawn
 * from a shuffled bag ([ShuffleBag]). A notification in the shade only (no
 * card over other apps): the passage in Arabic under a title that takes
 * turns ("An ayah for you today", "A moment for reflection"), the
 * reference beside the app's name. A tap opens the passage with its meaning
 * in the app.
 */
data class AyahText(
    val id: String,
    val arabic: String,
    val reference: String,
    val verse: Int,
    val ramadanOnly: Boolean,
) {
    fun toJson(): JSONObject = JSONObject()
        .put("id", id)
        .put("arabic", arabic)
        .put("reference", reference)
        .put("verse", verse)
        .put("ramadanOnly", ramadanOnly)

    companion object {
        fun fromJson(o: JSONObject) = AyahText(
            id = o.getString("id"),
            arabic = o.getString("arabic"),
            reference = o.getString("reference"),
            verse = o.getInt("verse"),
            ramadanOnly = o.optBoolean("ramadanOnly", false),
        )

        fun fromMap(m: Map<*, *>) = AyahText(
            id = m["id"] as String,
            arabic = m["arabic"] as String,
            reference = m["reference"] as String,
            verse = (m["verse"] as Number).toInt(),
            ramadanOnly = m["ramadanOnly"] as Boolean? ?: false,
        )
    }
}

/**
 * The rule: one passage a day, at a minute drawn from the day and [seed]
 * (the same day always gives the same minute on this phone), between
 * [fromHour] and [toHour] (local time); moved past any [avoid] span it falls
 * in (a prayer); none that day if that pushes it to [toHour]. None at or
 * before [quietUntil]. A span is two instants in milliseconds, the start
 * (inclusive) and the end (exclusive). Passages marked [AyahText.ramadanOnly] only within a
 * [ramadan] span.
 */
data class AyahPlan(
    val titles: List<String>,
    val fromHour: Int,
    val toHour: Int,
    val quietUntil: Long?,
    val avoid: List<LongArray>,
    val ramadan: List<LongArray>,
    val items: List<AyahText>,
) {
    /** The slot of the day [days] days from [t]'s day, or none. */
    fun slotOfDay(t: Long, days: Int, seed: Long): Long? {
        val minutes = (toHour - fromHour) * 60
        if (minutes <= 0) return null
        val day = Calendar.getInstance().apply {
            timeInMillis = t
            add(Calendar.DAY_OF_YEAR, days)
            set(Calendar.HOUR_OF_DAY, fromHour)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val key = day.get(Calendar.YEAR) * 1000L + day.get(Calendar.DAY_OF_YEAR)
        val start = day.timeInMillis
        val end = (day.clone() as Calendar).apply { set(Calendar.HOUR_OF_DAY, toHour) }.timeInMillis
        var at = start + Math.floorMod(mix(key xor seed), minutes.toLong()) * MINUTE_MS
        var moved = true
        while (moved) {
            moved = false
            for (span in avoid) {
                if (at >= span[0] && at < span[1]) {
                    at = span[1] + MINUTE_MS
                    moved = true
                }
            }
        }
        return if (at < end) at else null
    }

    /** The first slot after [t], and after [quietUntil]. */
    fun next(t: Long, seed: Long): Long? {
        val after = maxOf(t, quietUntil ?: Long.MIN_VALUE)
        for (days in 0..2) slotOfDay(after, days, seed)?.takeIf { it > after }?.let { return it }
        return null
    }

    /** The last slot at or before [t]. */
    fun latest(t: Long, seed: Long): Long? {
        for (days in 0 downTo -1) slotOfDay(t, days, seed)?.takeIf { it <= t }?.let { return it }
        return null
    }

    fun inRamadan(t: Long) = ramadan.any { t >= it[0] && t < it[1] }

    fun toJson(): JSONObject = JSONObject()
        .put("titles", JSONArray(titles))
        .put("from", fromHour)
        .put("to", toHour)
        .put("quietUntil", quietUntil ?: JSONObject.NULL)
        .put("avoid", spansToJson(avoid))
        .put("ramadan", spansToJson(ramadan))
        .put("items", JSONArray().apply { items.forEach { put(it.toJson()) } })

    companion object {
        private const val MINUTE_MS = 60_000L

        /** SplitMix64's finaliser: neighbouring days get unrelated minutes. */
        private fun mix(x: Long): Long {
            var z = x + -0x61c8864680b583ebL
            z = (z xor (z ushr 30)) * -0x40a7b892e31b1a47L
            z = (z xor (z ushr 27)) * -0x6b2fb644ecceee15L
            return z xor (z ushr 31)
        }

        private fun spansToJson(spans: List<LongArray>) = JSONArray().apply {
            spans.forEach { put(JSONArray().put(it[0]).put(it[1])) }
        }

        private fun spansFromJson(a: JSONArray?): List<LongArray> =
            if (a == null) emptyList() else (0 until a.length()).map {
                val s = a.getJSONArray(it)
                longArrayOf(s.getLong(0), s.getLong(1))
            }

        private fun spansFromList(l: Any?): List<LongArray> = (l as List<*>? ?: emptyList<Any>()).map {
            val s = it as List<*>
            longArrayOf((s[0] as Number).toLong(), (s[1] as Number).toLong())
        }

        fun fromJson(o: JSONObject): AyahPlan {
            val titles = o.getJSONArray("titles")
            val items = o.getJSONArray("items")
            return AyahPlan(
                titles = (0 until titles.length()).map { titles.getString(it) },
                fromHour = o.getInt("from"),
                toHour = o.getInt("to"),
                quietUntil = if (o.isNull("quietUntil")) null else o.getLong("quietUntil"),
                avoid = spansFromJson(o.optJSONArray("avoid")),
                ramadan = spansFromJson(o.optJSONArray("ramadan")),
                items = (0 until items.length()).map { AyahText.fromJson(items.getJSONObject(it)) },
            )
        }

        fun fromMap(m: Map<*, *>) = AyahPlan(
            titles = (m["titles"] as List<*>).map { it as String },
            fromHour = (m["from"] as Number).toInt(),
            toHour = (m["to"] as Number).toInt(),
            quietUntil = (m["quietUntil"] as Number?)?.toLong(),
            avoid = spansFromList(m["avoid"]),
            ramadan = spansFromList(m["ramadan"]),
            items = (m["items"] as List<*>).map { AyahText.fromMap(it as Map<*, *>) },
        )
    }
}

object AyahSchedule {
    private const val TAG = "RafiqAyah"
    private const val PREFS = "rafiq_ayah"
    private const val KEY_PLAN = "plan"
    private const val KEY_BAG = "bag"
    private const val KEY_LAST_ID = "last_id"
    private const val KEY_LAST_SLOT = "last_slot"
    private const val KEY_SEED = "seed"
    private const val KEY_TURN = "turn"
    private const val KEY_CHANNEL = "channel"
    const val ACTION_FIRE = "app.rafiq.rafiq.AYAH"

    /** The dhikr's alarm is request 0. */
    private const val REQUEST = 1

    /** An alarm this close before its slot counts as on time. */
    private const val EARLY_MS = 60_000L

    /** As the dhikr: at most this late while the phone is in use (Android's shortest window). */
    private const val WINDOW_MS = 10 * 60_000L

    /** How long after its minute a passage may still come (the phone asleep until then). */
    private const val TURN_MS = 3 * 3_600_000L

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Follows [plan] from now on (null: off) and sets the next alarm. Turned on just now: no missed slot today. */
    fun replace(context: Context, plan: AyahPlan?, channelName: String) {
        val prefs = prefs(context)
        val edit = prefs.edit().putString(KEY_CHANNEL, channelName)
        if (!prefs.contains(KEY_SEED)) edit.putLong(KEY_SEED, Random.nextLong())
        if (plan == null) {
            edit.remove(KEY_PLAN)
        } else {
            if (!prefs.contains(KEY_PLAN)) edit.putLong(KEY_LAST_SLOT, System.currentTimeMillis())
            edit.putString(KEY_PLAN, plan.toJson().toString())
        }
        edit.apply()
        arm(context)
    }

    private fun plan(context: Context): AyahPlan? {
        val raw = prefs(context).getString(KEY_PLAN, null) ?: return null
        return try {
            AyahPlan.fromJson(JSONObject(raw))
        } catch (e: Exception) {
            Log.w(TAG, "unreadable plan", e)
            null
        }
    }

    private fun seed(context: Context) = prefs(context).getLong(KEY_SEED, 0L)

    private fun alarm(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        REQUEST,
        Intent(context, DhikrReceiver::class.java).setAction(ACTION_FIRE),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    /** The next slot's alarm, in a window of [WINDOW_MS] (no exact-alarm permission needed). */
    fun arm(context: Context) {
        val manager = context.getSystemService(AlarmManager::class.java) ?: return
        val pending = alarm(context)
        manager.cancel(pending)
        val plan = plan(context) ?: return
        if (plan.items.isEmpty()) return
        val after = maxOf(System.currentTimeMillis(), prefs(context).getLong(KEY_LAST_SLOT, 0L))
        val next = plan.next(after, seed(context)) ?: return
        manager.setWindow(AlarmManager.RTC_WAKEUP, next, WINDOW_MS, pending)
    }

    fun fire(context: Context) {
        catchUp(context)
        arm(context)
    }

    fun restore(context: Context) {
        catchUp(context)
        arm(context)
    }

    /**
     * The passage of the latest slot that came and was not shown, while it
     * is still its turn ([TURN_MS]); a day missed brings nothing later.
     */
    private fun catchUp(context: Context) {
        val plan = plan(context) ?: return
        if (plan.items.isEmpty()) return
        val now = System.currentTimeMillis()
        val slot = plan.latest(now + EARLY_MS, seed(context)) ?: return
        val prefs = prefs(context)
        if (slot <= prefs.getLong(KEY_LAST_SLOT, 0L)) return
        prefs.edit().putLong(KEY_LAST_SLOT, slot).apply()
        if (plan.quietUntil != null && slot <= plan.quietUntil) return
        if (now - slot >= TURN_MS) return
        val offered = plan.items.filter { !it.ramadanOnly || plan.inRamadan(slot) }
        if (offered.isEmpty()) return
        val byId = offered.associateBy { it.id }
        val text = byId.getValue(ShuffleBag.draw(prefs, KEY_BAG, KEY_LAST_ID, byId.keys))
        val turn = prefs.getInt(KEY_TURN, 0)
        prefs.edit().putInt(KEY_TURN, turn + 1).apply()
        val title = if (plan.titles.isEmpty()) "" else plan.titles[turn % plan.titles.size]
        AyahNotification.post(context, title, text, prefs.getString(KEY_CHANNEL, null) ?: title)
    }
}

/**
 * The passage in the shade (default importance: the phone's sound, no
 * pop-up over what the user does). One at a time: the next replaces it.
 */
object AyahNotification {
    private const val CHANNEL = "ayah"

    /** lib/services/notification_ids.dart, `ayahNoteId`. */
    private const val ID = 3100

    /** A group of its own (Android 16 silences an ungrouped newcomer). */
    private const val GROUP = "ayah"

    /** Swiped away: told to [DhikrReceiver], for the notification log (PLAN.md §44). */
    const val ACTION_DISMISSED = "app.rafiq.rafiq.AYAH_DISMISSED"

    fun post(context: Context, title: String, text: AyahText, channelName: String) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Created, or renamed in the interface language.
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, channelName, NotificationManager.IMPORTANCE_DEFAULT).apply {
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                },
            )
        }
        val open = PendingIntent.getActivity(
            context,
            ID,
            Intent(context, MainActivity::class.java)
                .putExtra(DhikrNotification.EXTRA_OPEN, "ayah:${text.verse}")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val dismissed = PendingIntent.getBroadcast(
            context,
            ID,
            Intent(context, DhikrReceiver::class.java).setAction(ACTION_DISMISSED),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_rafiq)
            .setContentTitle(title)
            .setSubText(text.reference)
            .setContentText(text.arabic)
            .setStyle(Notification.BigTextStyle().bigText(text.arabic))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setGroup(GROUP)
            .setAutoCancel(true)
            .setContentIntent(open)
            .setDeleteIntent(dismissed)
            .build()
        try {
            manager.notify(ID, notification)
            NotifyEvents.add(context, NotifyEvents.AYAH_POSTED)
        } catch (e: SecurityException) {
            Log.w("RafiqAyah", "notification refused", e)
        }
    }
}
