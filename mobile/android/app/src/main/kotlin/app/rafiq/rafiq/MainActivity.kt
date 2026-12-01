package app.rafiq.rafiq

import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    /** What a tapped dhikr notification opened, until Dart asks. */
    private var launchOpen: String? = null

    /** Waiting for the user to come back from the "Appear on top" setting. */
    private var onScreenResult: MethodChannel.Result? = null

    /** A backup saved to, or opened from, a file the user picks. */
    private val backupFiles = BackupFiles(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/files")
            .setMethodCallHandler(backupFiles)
        // The speech model from Google Play (the `play` build; nothing in `sideload`).
        ModelPackChannel.register(flutterEngine, this)
        launchOpen = intent?.getStringExtra(DhikrNotification.EXTRA_OPEN)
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
