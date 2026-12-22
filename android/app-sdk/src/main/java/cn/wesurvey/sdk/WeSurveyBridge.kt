package cn.wesurvey.sdk

import android.os.Handler
import android.os.Looper
import android.webkit.JavascriptInterface

internal class WeSurveyBridge(private val session: WeSurveySession) {
    private val mainHandler = Handler(Looper.getMainLooper())

    @JavascriptInterface
    fun postMessage(json: String) {
        val event = WeSurveyEvent.parse(json) ?: return
        mainHandler.post { session.handleBridgeEvent(event) }
    }
}
