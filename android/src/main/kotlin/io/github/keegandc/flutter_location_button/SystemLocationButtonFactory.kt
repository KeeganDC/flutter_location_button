package io.github.keegandc.flutter_location_button

import android.Manifest
import android.app.Activity
import android.content.Context
import android.util.TypedValue
import android.view.View
import androidx.core.app.ActivityCompat
import androidx.core.locationbutton.LocationButton
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

internal class SystemLocationButtonFactory(
    private val messenger: BinaryMessenger,
    private val activityProvider: () -> Activity?,
    private val permissionRequests: PermissionRequests,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        @Suppress("UNCHECKED_CAST")
        val params = args as? Map<String, Any?> ?: emptyMap()
        return SystemLocationButtonView(
            context = activityProvider() ?: context,
            activity = activityProvider(),
            channel = MethodChannel(messenger, "${FlutterLocationButtonPlugin.VIEW_TYPE}_$viewId"),
            params = params,
            permissionRequests = permissionRequests,
        )
    }
}

/**
 * Hosts an [androidx.core.locationbutton.LocationButton].
 *
 * On Android 17+ the system renders the button and grants session-scoped
 * precise location. On older versions the library shows a local look-alike and
 * this view requests the standard location permissions.
 */
internal class SystemLocationButtonView(
    context: Context,
    private val activity: Activity?,
    private val channel: MethodChannel,
    params: Map<String, Any?>,
    private val permissionRequests: PermissionRequests,
) : PlatformView {

    private val button = LocationButton(context, null, 0, 0)

    init {
        button.id = View.generateViewId()
        activity?.let { button.parentActivity = it }
        button.setTextType((params["textType"] as? Int) ?: LocationButton.TEXT_TYPE_NONE)
        (params["backgroundColor"] as? Number)?.let { button.setBackgroundColor(it.toInt()) }
        (params["iconTint"] as? Number)?.let { button.setIconTint(it.toInt()) }
        (params["textColor"] as? Number)?.let { button.setTextColor(it.toInt()) }
        (params["strokeColor"] as? Number)?.let { button.setStrokeColor(it.toInt()) }
        (params["strokeWidth"] as? Number)?.let { button.setStrokeWidth(dp(context, it).toInt()) }
        (params["cornerRadius"] as? Number)?.let { button.setCornerRadius(dp(context, it)) }
        (params["pressedCornerRadius"] as? Number)?.let {
            button.setPressedCornerRadius(dp(context, it))
        }
        button.contentDescription = params["contentDescription"] as? String

        button.setOnPermissionResultListener { granted -> sendResult(granted) }
        button.setOnRequestPermissionsListener { requestFallbackPermissions() }
        button.setOnErrorListener { error ->
            channel.invokeMethod("onError", error.message ?: error.javaClass.simpleName)
        }
    }

    private fun requestFallbackPermissions() {
        val host = activity
        if (host == null) {
            sendResult(false)
            return
        }
        val code = permissionRequests.add { _, _ ->
            sendResult(FlutterLocationButtonPlugin.locationAccess(host) != "denied")
        }
        ActivityCompat.requestPermissions(
            host,
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION,
            ),
            code,
        )
    }

    private fun sendResult(granted: Boolean) {
        val access = activity?.let { FlutterLocationButtonPlugin.locationAccess(it) }
            ?: if (granted) "precise" else "denied"
        channel.invokeMethod(
            "onPermissionResult",
            mapOf("granted" to granted, "access" to access),
        )
    }

    override fun getView(): View = button

    override fun dispose() {
        button.setOnPermissionResultListener(null)
        button.setOnRequestPermissionsListener(null)
        button.setOnErrorListener(null)
    }

    private fun dp(context: Context, value: Number): Float = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        value.toFloat(),
        context.resources.displayMetrics,
    )
}
