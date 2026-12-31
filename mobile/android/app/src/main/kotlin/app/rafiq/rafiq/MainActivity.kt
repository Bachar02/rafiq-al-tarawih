package app.rafiq.rafiq

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Bundle
import android.util.Log
import android.provider.Settings
import app.rafiq.rafiq.glance.GlanceClock
import app.rafiq.rafiq.glance.GlanceStore
import app.rafiq.rafiq.glance.GlanceWidgets
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    /** What a tapped dhikr notification opened, until Dart asks. */
    private var launchOpen: String? = null

    /** The home-screen widget's channel (PLAN.md §45). */
    private var glance: MethodChannel? = null

    /** What a widget tap opened (`glance:chart`…), until Dart asks. Never a notification's. */
    private var launchGlance: String? = null

    /** Dart listens for widget taps (it took the launch tap); before that, a tap waits as the launch tap. */
    private var glanceListening = false

    /** Waiting for the user to come back from the "Appear on top" setting. */
    private var onScreenResult: MethodChannel.Result? = null

    /**
     * Brought back by Android (after a configuration change, or its process
     * ended): the intent still carries the tap that first opened the app,
     * already handled then.
     */
    private var restored = false

    override fun onCreate(savedInstanceState: Bundle?) {
        restored = savedInstanceState != null
        super.onCreate(savedInstanceState)
    }

    /** A backup saved to, or opened from, a file the user picks. */
    private val backupFiles = BackupFiles(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/files")
            .setMethodCallHandler(backupFiles)
        // The speech model from Google Play (the `play` build; nothing in `sideload`).
        ModelPackChannel.register(flutterEngine, this)
        // Settings → About (PLAN.md §50): the version, and an email to the developer.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/about").setMethodCallHandler { call, result ->
            when (call.method) {
                "version" -> {
                    @Suppress("DEPRECATION")
                    result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                }
                // The email app, the address and subject filled in; false if the phone has none.
                "write" -> {
                    val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:"))
                        .putExtra(Intent.EXTRA_EMAIL, arrayOf(call.argument<String>("to")))
                        .putExtra(Intent.EXTRA_SUBJECT, "${call.argument<String>("subject")} (Android ${Build.VERSION.RELEASE})")
                    result.success(
                        try {
                            startActivity(intent)
                            true
                        } catch (e: ActivityNotFoundException) {
                            false
                        },
                    )
                }
                else -> result.notImplemented()
            }
        }
        // A dhikr's count complete (PLAN.md §53.2): two short pulses, felt
        // whatever the phone's touch vibration (that setting softens or mutes
        // Flutter's HapticFeedback).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/haptics").setMethodCallHandler { call, result ->
            when (call.method) {
                "done" -> {
                    Haptics.done(applicationContext)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        // The prayer times in the notification bar (PLAN.md §53.3).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/prayer_bar").setMethodCallHandler { call, result ->
            when (call.method) {
                "replace" -> {
                    PrayerBar.replace(applicationContext, call.arguments as? Map<*, *>)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        launchGlance = if (restored) null else intent?.getStringExtra(GlanceWidgets.EXTRA_TAP)?.let { "glance:$it" }
        glance = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/glance").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    // A new snapshot: kept, drawn, and the next redraw set. Off the main thread:
                    // drawing the charts takes a few milliseconds per widget.
                    "update" -> {
                        val json = call.arguments as? String
                        val app = applicationContext
                        // Whatever fails, the app stays up and Dart hears back
                        // (its queue waits for the answer).
                        Thread {
                            val error = try {
                                if (json != null) GlanceStore.save(app, json)
                                GlanceWidgets.drawAll(app)
                                GlanceClock.arm(app)
                                null
                            } catch (e: Exception) {
                                Log.w("Glance", "update failed", e)
                                e
                            }
                            Handler(Looper.getMainLooper()).post {
                                if (error == null) result.success(null) else result.error("update", error.message, null)
                            }
                        }.start()
                    }
                    "placed" -> result.success(GlanceWidgets.placed(applicationContext))
                    "takeLaunchTap" -> {
                        result.success(launchGlance)
                        launchGlance = null
                        glanceListening = true
                    }
                    else -> result.notImplemented()
                }
            }
        }
        launchOpen = if (restored) null else intent?.getStringExtra(DhikrNotification.EXTRA_OPEN)
        // The dhikr's notification tapped: it was seen, its card goes too.
        if (launchOpen == DHIKR_OPEN) DhikrCard.hide(applicationContext)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/dhikr").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "schedule" -> {
                        DhikrSchedule.replace(
                            applicationContext,
                            call.argument<Map<*, *>>("plan")?.let(DhikrPlan::fromMap),
                            call.argument<String>("channelName") ?: "",
                            call.argument<String>("closeLabel") ?: "",
                        )
                        result.success(null)
                    }
                    "scheduleAyah" -> {
                        AyahSchedule.replace(
                            applicationContext,
                            call.argument<Map<*, *>>("plan")?.let(AyahPlan::fromMap),
                            call.argument<String>("channelName") ?: "",
                        )
                        result.success(null)
                    }
                    "show" -> {
                        call.argument<Map<*, *>>("plan")?.let {
                            DhikrSchedule.showNow(
                                applicationContext,
                                DhikrPlan.fromMap(it),
                                call.argument<String>("channelName"),
                                call.argument<String>("closeLabel"),
                            )
                        }
                        result.success(null)
                    }
                    "canShowOnScreen" -> result.success(Settings.canDrawOverlays(this@MainActivity))
                    // The setting, whether allowed or not: it is also where
                    // the permission is taken back.
                    "requestShowOnScreen" -> {
                        onScreenResult?.success(Settings.canDrawOverlays(this@MainActivity))
                        onScreenResult = result
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(
                                Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")),
                                ON_SCREEN_REQUEST,
                            )
                        } catch (e: Exception) {
                            // No such screen on this phone (Android Go).
                            onScreenResult = null
                            result.success(Settings.canDrawOverlays(this@MainActivity))
                        }
                    }
                    // Android's notification settings for the app (PLAN.md §44).
                    "openNotificationSettings" -> {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                            )
                        } catch (e: Exception) {
                            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                        }
                        result.success(null)
                    }
                    // What the app's own notifications saw (PLAN.md §44).
                    "takeEvents" -> result.success(NotifyEvents.take(applicationContext))
                    "takeLaunchOpen" -> {
                        result.success(launchOpen)
                        launchOpen = null
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // A widget tap: its own way in, never the notifications' "open".
        intent.getStringExtra(GlanceWidgets.EXTRA_TAP)?.let {
            // The app was starting (a task brought back after its process
            // ended): Dart is not listening yet, so the tap waits for it.
            if (glanceListening) glance?.invokeMethod("tap", "glance:$it") else launchGlance = "glance:$it"
            return
        }
        val open = intent.getStringExtra(DhikrNotification.EXTRA_OPEN) ?: return
        if (open == DHIKR_OPEN) DhikrCard.hide(applicationContext)
        channel?.invokeMethod("open", open)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (backupFiles.onResult(requestCode, resultCode, data)) return
        if (requestCode != ON_SCREEN_REQUEST) return
        val result = onScreenResult ?: return
        onScreenResult = null
        // Some Android versions report the change a moment late.
        Handler(Looper.getMainLooper()).postDelayed({ result.success(Settings.canDrawOverlays(this)) }, 300)
    }

    private companion object {
        const val ON_SCREEN_REQUEST = 4207

        /** What a dhikr's notification opens ([DhikrNotification]); an ayah's is `ayah:<verse>`. */
        const val DHIKR_OPEN = "adhkar"
    }
}
