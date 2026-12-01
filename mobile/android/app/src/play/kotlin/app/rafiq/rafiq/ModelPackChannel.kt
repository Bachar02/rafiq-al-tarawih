package app.rafiq.rafiq

import android.app.Activity
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Task
import com.google.android.play.core.assetpacks.AssetPackException
import com.google.android.play.core.assetpacks.AssetPackManager
import com.google.android.play.core.assetpacks.AssetPackManagerFactory
import com.google.android.play.core.assetpacks.AssetPackState
import com.google.android.play.core.assetpacks.AssetPackStateUpdateListener
import com.google.android.play.core.assetpacks.AssetPackStates
import com.google.android.play.core.assetpacks.model.AssetPackErrorCode
import com.google.android.play.core.assetpacks.model.AssetPackStatus
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The speech model's asset pack, `model_pack` (PLAN.md §43), for Dart's
 * `PlayModelPack`. Google Play downloads it right after the install or an
 * update (fast-follow); this only asks where it is, resumes it, and passes
 * on its progress.
 *
 * Every answer is a map: `status` (a name, see [statusName]), `error` (a
 * name, or null), `downloaded` and `total` (bytes), and `path`: the folder
 * holding the pack's files once it is complete, asked afresh each time (an
 * update invalidates it, so it is never cached).
 */
object ModelPackChannel {
    fun register(engine: FlutterEngine, activity: Activity) {
        val pack = ModelPack(activity)
        MethodChannel(engine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/model_pack").setMethodCallHandler(pack)
        EventChannel(engine.dartExecutor.binaryMessenger, "app.rafiq.rafiq/model_pack/states").setStreamHandler(pack)
    }
}

private class ModelPack(private val activity: Activity) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private val manager: AssetPackManager = AssetPackManagerFactory.getInstance(activity.applicationContext)
    private val main = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null

    private val listener = AssetPackStateUpdateListener { state ->
        if (state.name() == PACK) main.post { sink?.success(describe(state)) }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "state" -> {
                val location = manager.getPackLocation(PACK)?.assetsPath()
                if (location != null) {
                    result.success(completed(location))
                } else {
                    answer(manager.getPackStates(listOf(PACK)), result)
                }
            }
            // Starts the download, or resumes a canceled or failed one.
            "fetch" -> answer(manager.fetch(listOf(PACK)), result)
            // Waiting for Wi-Fi: Play's own dialog asks to use mobile data.
            "confirm" -> manager.showConfirmationDialog(activity).addOnCompleteListener { task ->
                result.success(task.isSuccessful && task.result == Activity.RESULT_OK)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        manager.registerListener(listener)
    }

    override fun onCancel(arguments: Any?) {
        manager.unregisterListener(listener)
        sink = null
    }

    private fun answer(task: Task<AssetPackStates>, result: MethodChannel.Result) {
        task.addOnCompleteListener { done ->
            if (done.isSuccessful) {
                val state = done.result.packStates()[PACK]
                result.success(if (state == null) failed("PACK_UNAVAILABLE") else describe(state))
            } else {
                val e = done.exception
                result.success(failed(if (e is AssetPackException) errorName(e.errorCode) else "INTERNAL_ERROR"))
            }
        }
    }

    private fun describe(state: AssetPackState): Map<String, Any?> {
        val path =
            if (state.status() == AssetPackStatus.COMPLETED) manager.getPackLocation(PACK)?.assetsPath() else null
        return mapOf(
            "status" to statusName(state.status()),
            "error" to if (state.errorCode() == AssetPackErrorCode.NO_ERROR) null else errorName(state.errorCode()),
            "downloaded" to state.bytesDownloaded(),
            "total" to state.totalBytesToDownload(),
            "path" to path,
        )
    }

    private fun completed(path: String): Map<String, Any?> =
        mapOf("status" to "COMPLETED", "error" to null, "downloaded" to 0L, "total" to 0L, "path" to path)

    private fun failed(error: String): Map<String, Any?> =
        mapOf("status" to "FAILED", "error" to error, "downloaded" to 0L, "total" to 0L, "path" to null)

    companion object {
        const val PACK = "model_pack"

        fun statusName(status: Int): String = when (status) {
            AssetPackStatus.NOT_INSTALLED -> "NOT_INSTALLED"
            AssetPackStatus.PENDING -> "PENDING"
            AssetPackStatus.WAITING_FOR_WIFI -> "WAITING_FOR_WIFI"
            AssetPackStatus.REQUIRES_USER_CONFIRMATION -> "REQUIRES_USER_CONFIRMATION"
            AssetPackStatus.DOWNLOADING -> "DOWNLOADING"
            AssetPackStatus.TRANSFERRING -> "TRANSFERRING"
            AssetPackStatus.COMPLETED -> "COMPLETED"
            AssetPackStatus.FAILED -> "FAILED"
            AssetPackStatus.CANCELED -> "CANCELED"
            else -> "UNKNOWN"
        }

        fun errorName(code: Int): String = when (code) {
            AssetPackErrorCode.APP_UNAVAILABLE -> "APP_UNAVAILABLE"
            AssetPackErrorCode.PACK_UNAVAILABLE -> "PACK_UNAVAILABLE"
            AssetPackErrorCode.INVALID_REQUEST -> "INVALID_REQUEST"
            AssetPackErrorCode.DOWNLOAD_NOT_FOUND -> "DOWNLOAD_NOT_FOUND"
            AssetPackErrorCode.API_NOT_AVAILABLE -> "API_NOT_AVAILABLE"
            AssetPackErrorCode.NETWORK_ERROR -> "NETWORK_ERROR"
            AssetPackErrorCode.ACCESS_DENIED -> "ACCESS_DENIED"
            AssetPackErrorCode.INSUFFICIENT_STORAGE -> "INSUFFICIENT_STORAGE"
            AssetPackErrorCode.APP_NOT_OWNED -> "APP_NOT_OWNED"
            AssetPackErrorCode.UNRECOGNIZED_INSTALLATION -> "UNRECOGNIZED_INSTALLATION"
            else -> "INTERNAL_ERROR"
        }
    }
}
