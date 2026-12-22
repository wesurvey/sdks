package cn.wesurvey.sdk

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.os.Looper
import java.util.concurrent.ConcurrentHashMap

object WeSurvey {
    @Volatile
    private var current: WeSurveySession? = null
    private val sessions = ConcurrentHashMap<String, WeSurveySession>()

    internal fun findSession(id: String): WeSurveySession? = sessions[id]

    internal fun clearCurrent(session: WeSurveySession) {
        sessions.remove(session.id)
        if (current === session) {
            current = null
        }
    }

    /**
     * 打开问卷。已有前台 Session 时抛出 [WeSurveyException] `already_presented`。
     * 任意 Activity 即可，不要求 FragmentActivity。
     */
    @JvmStatic
    @JvmOverloads
    fun present(
        activity: Activity,
        url: String,
        configuration: WeSurveyConfiguration = WeSurveyConfiguration(),
        onEvent: ((WeSurveyEvent) -> Unit)? = null,
    ): WeSurveySession {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            throw WeSurveyException.loadFailed("present must be called on the main thread")
        }
        if (current?.isPresented == true) {
            throw WeSurveyException.alreadyPresented()
        }
        if (activity.isFinishing || activity.isDestroyed) {
            throw WeSurveyException.missingPresenter()
        }
        val prepared = WeSurveyUrl.appendingSdkQuery(url)
        val allowlist = WeSurveyAllowlist(prepared, configuration.extraAllowedHosts)
        val session = WeSurveySession(prepared, allowlist, configuration, onEvent)
        session.markPresented()
        sessions[session.id] = session
        current = session
        try {
            val intent = Intent(activity, WeSurveyActivity::class.java)
                .putExtra(WeSurveyActivity.EXTRA_SESSION_ID, session.id)
            activity.startActivity(intent)
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                @Suppress("DEPRECATION")
                activity.overridePendingTransition(0, 0)
            }
        } catch (error: RuntimeException) {
            session.isPresented = false
            clearCurrent(session)
            throw WeSurveyException.loadFailed(error.message ?: "failed to start WeSurveyActivity")
        }
        return session
    }
}
