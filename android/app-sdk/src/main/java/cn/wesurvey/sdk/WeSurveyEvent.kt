package cn.wesurvey.sdk

import org.json.JSONObject

data class WeSurveyEvent(
    val type: String,
    val payload: Map<String, Any?> = emptyMap(),
) {
    val answerHash: String?
        get() = payload["answer_hash"] as? String

    val autoClose: Boolean
        get() = when (val value = payload["auto_close"]) {
            is Boolean -> value
            is Number -> value.toInt() != 0
            else -> true
        }

    val reason: String?
        get() = payload["reason"] as? String

    val errorCode: String?
        get() = payload["code"] as? String

    companion object {
        @JvmStatic
        fun parse(raw: Any?): WeSurveyEvent? {
            val json = when (raw) {
                is JSONObject -> raw
                is String -> runCatching { JSONObject(raw) }.getOrNull() ?: return null
                else -> return null
            }
            if (json.optString("source") != "wesurvey" || json.optInt("version") != 1) {
                return null
            }
            val type = json.optString("type")
            if (type.isNullOrEmpty()) {
                return null
            }
            val payloadJson = json.optJSONObject("payload")
            val payload = mutableMapOf<String, Any?>()
            if (payloadJson != null) {
                payloadJson.keys().forEach { key ->
                    payload[key] = payloadJson.opt(key)
                }
            }
            return WeSurveyEvent(type, payload)
        }
    }
}
