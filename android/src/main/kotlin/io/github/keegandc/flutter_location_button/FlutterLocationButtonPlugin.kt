package io.github.keegandc.flutter_location_button

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Approximate-location permission API plus the Android system Location Button
 * platform view.
 */
class FlutterLocationButtonPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener {

    private lateinit var channel: MethodChannel
    private var activityBinding: ActivityPluginBinding? = null
    private val permissionRequests = PermissionRequests()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler(this)
        binding.platformViewRegistry.registerViewFactory(
            VIEW_TYPE,
            SystemLocationButtonFactory(binding.binaryMessenger, ::currentActivity, permissionRequests),
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkLocationPermission" -> {
                val activity = currentActivity()
                if (activity == null) {
                    result.error(NO_ACTIVITY, "Plugin is not attached to an activity.", null)
                } else {
                    result.success(locationAccess(activity))
                }
            }
            "requestApproximateLocationPermission" -> requestApproximate(result)
            else -> result.notImplemented()
        }
    }

    private fun requestApproximate(result: MethodChannel.Result) {
        val activity = currentActivity()
        if (activity == null) {
            result.error(NO_ACTIVITY, "Plugin is not attached to an activity.", null)
            return
        }
        if (isGranted(activity, Manifest.permission.ACCESS_COARSE_LOCATION)) {
            result.success(GRANTED)
            return
        }
        val requestCode = permissionRequests.add { _, _ ->
            result.success(
                when {
                    isGranted(activity, Manifest.permission.ACCESS_COARSE_LOCATION) -> GRANTED
                    ActivityCompat.shouldShowRequestPermissionRationale(
                        activity,
                        Manifest.permission.ACCESS_COARSE_LOCATION,
                    ) -> DENIED
                    else -> PERMANENTLY_DENIED
                },
            )
        }
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION),
            requestCode,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean = permissionRequests.complete(requestCode, permissions, grantResults)

    private fun currentActivity(): Activity? = activityBinding?.activity

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
    }

    companion object {
        const val CHANNEL = "io.github.keegandc/flutter_location_button"
        const val VIEW_TYPE = "io.github.keegandc/flutter_location_button/system_button"
        const val NO_ACTIVITY = "no_activity"
        const val GRANTED = "granted"
        const val DENIED = "denied"
        const val PERMANENTLY_DENIED = "permanentlyDenied"

        fun isGranted(activity: Activity, permission: String): Boolean =
            ContextCompat.checkSelfPermission(activity, permission) ==
                PackageManager.PERMISSION_GRANTED

        /** Returns `precise`, `approximate` or `denied`. */
        fun locationAccess(activity: Activity): String = when {
            isGranted(activity, Manifest.permission.ACCESS_FINE_LOCATION) -> "precise"
            isGranted(activity, Manifest.permission.ACCESS_COARSE_LOCATION) -> "approximate"
            else -> "denied"
        }
    }
}

/** Tracks in-flight runtime permission requests by request code. */
class PermissionRequests {
    private var nextCode = FIRST_CODE
    private val pending = mutableMapOf<Int, (Array<out String>, IntArray) -> Unit>()

    fun add(callback: (Array<out String>, IntArray) -> Unit): Int {
        val code = nextCode
        nextCode = if (nextCode >= LAST_CODE) FIRST_CODE else nextCode + 1
        pending[code] = callback
        return code
    }

    fun complete(code: Int, permissions: Array<out String>, grantResults: IntArray): Boolean {
        val callback = pending.remove(code) ?: return false
        callback(permissions, grantResults)
        return true
    }

    private companion object {
        // Request codes must fit in the lower 16 bits.
        const val FIRST_CODE = 46100
        const val LAST_CODE = 46199
    }
}
