package app.rafiq.rafiq

import android.content.Context
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * What the app's own notifications saw while Dart was not looking (PLAN.md
 * §44): an ayah posted or swiped away, a dhikr shown or its card closed.
 * Kept in the app's own preferences until Dart takes them ([take]), then
 * cleared; Dart folds them into the notification log. At most [MAX] wait:
 * the oldest go first.
 */
object NotifyEvents {
    const val AYAH_POSTED = "ayah_posted"
    const val AYAH_DISMISSED = "ayah_dismissed"
    const val DHIKR_SHOWN = "dhikr_shown"
    const val DHIKR_CLOSED = "dhikr_closed"

    private const val PREFS = "rafiq_notify_events"
    private const val KEY = "events"
    private const val MAX = 300

    private val lock = Any()

    fun add(context: Context, kind: String, at: Long = System.currentTimeMillis()) {
        synchronized(lock) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val list = read(prefs.getString(KEY, null))
            list.put(JSONObject().put("k", kind).put("t", at))
            val kept = if (list.length() <= MAX) list else JSONArray().apply {
                for (i in list.length() - MAX until list.length()) put(list.get(i))
            }
            prefs.edit().putString(KEY, kept.toString()).commit()
        }
    }

    /** Every event waiting, oldest first, as JSON; none are left behind. */
    fun take(context: Context): String {
        synchronized(lock) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY, null) ?: return "[]"
            prefs.edit().remove(KEY).commit()
            return read(raw).toString()
        }
    }

    private fun read(raw: String?): JSONArray = try {
        if (raw == null) JSONArray() else JSONArray(raw)
    } catch (e: Exception) {
        Log.w("RafiqEvents", "unreadable events dropped", e)
        JSONArray()
    }
}
