package app.rafiq.rafiq

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log

/**
 * The vibrations that say something (PLAN.md §53.2). Not touch feedback:
 * the phone's "touch vibration" setting, which some phones keep very soft
 * or off, does not mute them. The phone's own silent and vibration modes
 * still apply.
 */
object Haptics {
    /** Two short pulses, 50 ms each, 70 ms apart: a dhikr's count complete. */
    private val DONE = longArrayOf(0, 50, 70, 50)

    private fun vibrator(context: Context): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator?
        }

    fun done(context: Context) {
        try {
            val vibrator = vibrator(context) ?: return
            if (!vibrator.hasVibrator()) return
            vibrator.vibrate(VibrationEffect.createWaveform(DONE, -1))
        } catch (e: Exception) {
            Log.w("RafiqHaptics", "vibration failed", e)
        }
    }
}
