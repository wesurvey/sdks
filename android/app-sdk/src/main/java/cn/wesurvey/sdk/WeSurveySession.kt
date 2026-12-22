package cn.wesurvey.sdk

import android.os.Handler
import android.os.Looper
import java.util.UUID

class WeSurveySession internal constructor(
    internal val surveyUrl: String,
    internal val allowlist: WeSurveyAllowlist,
    internal val configuration: WeSurveyConfiguration,
    private val onEvent: ((WeSurveyEvent) -> Unit)?,
) {
    internal val id: String = UUID.randomUUID().toString()

    @Volatile
    var isPresented: Boolean = false
        internal set

    private val mainHandler = Handler(Looper.getMainLooper())
    private var activity: WeSurveyActivity? = null
    private var didEmitDismissed = false

    fun dismiss() {
        dismiss("host")
    }

    internal fun dismiss(reason: String) {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            mainHandler.post { dismiss(reason) }
            return
        }
        if (!isPresented) {
            return
        }
        isPresented = false
        WeSurvey.clearCurrent(this)
        val closing = activity
        activity = null
        closing?.finishWithoutTransition()
        emit(WeSurveyEvent("dismissed", mapOf("reason" to reason)))
    }

    internal fun attach(activity: WeSurveyActivity) {
        this.activity = activity
    }

    internal fun detach(activity: WeSurveyActivity) {
        if (this.activity === activity) {
            this.activity = null
        }
    }

    internal fun markPresented() {
        isPresented = true
    }

    internal fun emit(event: WeSurveyEvent) {
        if (event.type == "dismissed") {
            if (didEmitDismissed) {
                return
            }
            didEmitDismissed = true
        }
        mainHandler.post { onEvent?.invoke(event) }
    }

    internal fun handleBridgeEvent(event: WeSurveyEvent) {
        emit(event)
        if (event.type == "submitted" && configuration.dismissOnSubmit && event.autoClose) {
            dismiss("submitted")
        }
    }
}
