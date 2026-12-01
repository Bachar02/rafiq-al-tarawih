package app.rafiq.rafiq

import android.app.Activity
import io.flutter.embedding.engine.FlutterEngine

/**
 * The sideload build bundles the speech model (assets/models/): there is no
 * asset pack to ask Google Play for, and no Play code in this build
 * (PLAN.md §43). The `play` build's version of this object has the channel.
 */
object ModelPackChannel {
    @Suppress("UNUSED_PARAMETER")
    fun register(engine: FlutterEngine, activity: Activity) {}
}
