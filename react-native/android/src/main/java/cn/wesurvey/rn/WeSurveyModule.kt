package cn.wesurvey.rn

import cn.wesurvey.sdk.WeSurvey
import cn.wesurvey.sdk.WeSurveyConfiguration
import cn.wesurvey.sdk.WeSurveyException
import cn.wesurvey.sdk.WeSurveyPresentationMode
import cn.wesurvey.sdk.WeSurveySession
import com.facebook.react.bridge.Arguments
import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.ReactContextBaseJavaModule
import com.facebook.react.bridge.ReactMethod
import com.facebook.react.bridge.ReadableMap
import com.facebook.react.bridge.WritableArray
import com.facebook.react.bridge.WritableMap
import com.facebook.react.modules.core.DeviceEventManagerModule
import org.json.JSONArray
import org.json.JSONObject

class WeSurveyModule(private val reactContext: ReactApplicationContext) :
    ReactContextBaseJavaModule(reactContext) {
    private var session: WeSurveySession? = null

    override fun getName(): String = "WeSurvey"

    @ReactMethod
    fun present(options: ReadableMap, promise: Promise) {
        val activity = reactContext.currentActivity
        if (activity == null) {
            promise.reject("missing_presenter", "Activity is required")
            return
        }
        val url = options.getString("url")
        if (url.isNullOrEmpty()) {
            promise.reject("invalid_url", "URL is required")
            return
        }
        val configuration = WeSurveyConfiguration(
            presentationMode = if (options.hasKey("presentationMode") &&
                options.getString("presentationMode") == "fullScreen"
            ) {
                WeSurveyPresentationMode.FullScreen
            } else {
                WeSurveyPresentationMode.HalfSheet
            },
            portraitHeightFraction = if (options.hasKey("portraitHeightFraction")) {
                options.getDouble("portraitHeightFraction")
            } else {
                0.8
            },
            landscapeWidthFraction = if (options.hasKey("landscapeWidthFraction")) {
                options.getDouble("landscapeWidthFraction")
            } else {
                0.5
            },
            dismissOnSubmit = !options.hasKey("dismissOnSubmit") || options.getBoolean("dismissOnSubmit"),
            dismissOnBackdrop = !options.hasKey("dismissOnBackdrop") || options.getBoolean("dismissOnBackdrop"),
            extraAllowedHosts = readStringList(options, "extraAllowedHosts"),
        )
        activity.runOnUiThread {
            try {
                session = WeSurvey.present(activity, url, configuration) { event ->
                    val map = Arguments.createMap()
                    map.putString("type", event.type)
                    map.putMap("payload", toWritableMap(event.payload))
                    reactContext
                        .getJSModule(DeviceEventManagerModule.RCTDeviceEventEmitter::class.java)
                        .emit("WeSurveyEvent", map)
                }
                promise.resolve(null)
            } catch (error: WeSurveyException) {
                promise.reject(error.code, error.message)
            }
        }
    }

    @ReactMethod
    fun dismiss(promise: Promise) {
        val activity = reactContext.currentActivity
        if (activity == null) {
            session?.dismiss()
            promise.resolve(null)
            return
        }
        activity.runOnUiThread {
            session?.dismiss()
            promise.resolve(null)
        }
    }

    private fun toWritableMap(source: Map<*, *>): WritableMap {
        val map = Arguments.createMap()
        source.forEach { (key, value) ->
            val name = key?.toString() ?: return@forEach
            putDynamicValue(map, name, value)
        }
        return map
    }

    private fun toWritableMap(source: JSONObject): WritableMap {
        val map = Arguments.createMap()
        val keys = source.keys()
        while (keys.hasNext()) {
            val name = keys.next()
            putDynamicValue(map, name, source.opt(name))
        }
        return map
    }

    private fun toWritableArray(source: Iterable<*>): WritableArray {
        val array = Arguments.createArray()
        source.forEach { pushDynamicValue(array, it) }
        return array
    }

    private fun toWritableArray(source: JSONArray): WritableArray {
        val array = Arguments.createArray()
        for (i in 0 until source.length()) {
            pushDynamicValue(array, source.opt(i))
        }
        return array
    }

    private fun putDynamicValue(map: WritableMap, key: String, value: Any?) {
        when (value) {
            null, JSONObject.NULL -> map.putNull(key)
            is Boolean -> map.putBoolean(key, value)
            is Number -> map.putDouble(key, value.toDouble())
            is String -> map.putString(key, value)
            is JSONObject -> map.putMap(key, toWritableMap(value))
            is JSONArray -> map.putArray(key, toWritableArray(value))
            is Map<*, *> -> map.putMap(key, toWritableMap(value))
            is Iterable<*> -> map.putArray(key, toWritableArray(value))
            is Array<*> -> map.putArray(key, toWritableArray(value.asList()))
            else -> map.putString(key, value.toString())
        }
    }

    private fun pushDynamicValue(array: WritableArray, value: Any?) {
        when (value) {
            null, JSONObject.NULL -> array.pushNull()
            is Boolean -> array.pushBoolean(value)
            is Number -> array.pushDouble(value.toDouble())
            is String -> array.pushString(value)
            is JSONObject -> array.pushMap(toWritableMap(value))
            is JSONArray -> array.pushArray(toWritableArray(value))
            is Map<*, *> -> array.pushMap(toWritableMap(value))
            is Iterable<*> -> array.pushArray(toWritableArray(value))
            is Array<*> -> array.pushArray(toWritableArray(value.asList()))
            else -> array.pushString(value.toString())
        }
    }

    private fun readStringList(options: ReadableMap, key: String): List<String> {
        if (!options.hasKey(key) || options.isNull(key)) {
            return emptyList()
        }
        val array = options.getArray(key) ?: return emptyList()
        val result = ArrayList<String>()
        for (i in 0 until array.size()) {
            array.getString(i)?.let { result.add(it) }
        }
        return result
    }

    @ReactMethod
    fun addListener(eventName: String) {
        // NativeEventEmitter
    }

    @ReactMethod
    fun removeListeners(count: Int) {
        // NativeEventEmitter
    }
}
