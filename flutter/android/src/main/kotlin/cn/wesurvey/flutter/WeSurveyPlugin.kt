package cn.wesurvey.flutter

import android.app.Activity
import cn.wesurvey.sdk.WeSurvey
import cn.wesurvey.sdk.WeSurveyConfiguration
import cn.wesurvey.sdk.WeSurveyException
import cn.wesurvey.sdk.WeSurveyPresentationMode
import cn.wesurvey.sdk.WeSurveySession
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class WeSurveyPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, EventChannel.StreamHandler, ActivityAware {
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private var activity: Activity? = null
    private var eventSink: EventChannel.EventSink? = null
    private var session: WeSurveySession? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel = MethodChannel(binding.binaryMessenger, "cn.wesurvey/sdk")
        methodChannel.setMethodCallHandler(this)
        eventChannel = EventChannel(binding.binaryMessenger, "cn.wesurvey/sdk/events")
        eventChannel.setStreamHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "present" -> present(call, result)
            "dismiss" -> {
                session?.dismiss()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun present(call: MethodCall, result: MethodChannel.Result) {
        val host = activity ?: run {
            result.error("missing_presenter", "Activity is required", null)
            return
        }
        val url = call.argument<String>("url") ?: run {
            result.error("invalid_url", "URL is required", null)
            return
        }
        val configuration = WeSurveyConfiguration(
            presentationMode = if (call.argument<String>("presentationMode") == "fullScreen") {
                WeSurveyPresentationMode.FullScreen
            } else {
                WeSurveyPresentationMode.HalfSheet
            },
            portraitHeightFraction = call.argument<Double>("portraitHeightFraction") ?: 0.8,
            landscapeWidthFraction = call.argument<Double>("landscapeWidthFraction") ?: 0.5,
            dismissOnSubmit = call.argument<Boolean>("dismissOnSubmit") ?: true,
            dismissOnBackdrop = call.argument<Boolean>("dismissOnBackdrop") ?: true,
            extraAllowedHosts = call.argument<List<*>>("extraAllowedHosts")
                ?.mapNotNull { it as? String }
                ?: emptyList(),
        )
        try {
            session = WeSurvey.present(host, url, configuration) { event ->
                eventSink?.success(mapOf("type" to event.type, "payload" to event.payload))
            }
            result.success(null)
        } catch (error: WeSurveyException) {
            result.error(error.code, error.message, null)
        }
    }
}
