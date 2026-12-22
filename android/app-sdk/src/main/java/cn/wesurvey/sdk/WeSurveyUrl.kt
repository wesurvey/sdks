package cn.wesurvey.sdk

import java.net.URI

object WeSurveyUrl {
    const val QUERY_NAME = "wesurvey_sdk"
    const val QUERY_VALUE = "1"
    const val USER_AGENT_PRODUCT = "WeSurveySDK/0.1.0"

    @JvmStatic
    fun appendingSdkQuery(url: String): String {
        if (url.isEmpty()) {
            throw WeSurveyException.invalidUrl()
        }
        val uri = runCatching { URI(url) }.getOrElse { throw WeSurveyException.invalidUrl() }
        validateScheme(uri)
        val rawQuery = uri.rawQuery ?: ""
        val pairs = if (rawQuery.isEmpty()) {
            mutableListOf()
        } else {
            rawQuery.split("&").filter { it.isNotEmpty() }.toMutableList()
        }
        pairs.removeAll { it == QUERY_NAME || it.startsWith("$QUERY_NAME=") }
        pairs.add("$QUERY_NAME=$QUERY_VALUE")
        val newQuery = pairs.joinToString("&")
        val authority = uri.rawAuthority
        if (authority.isNullOrEmpty() || uri.host.isNullOrEmpty()) {
            throw WeSurveyException.invalidUrl()
        }
        val path = uri.rawPath ?: ""
        val fragment = uri.rawFragment?.let { "#$it" } ?: ""
        return "${uri.scheme}://$authority$path?$newQuery$fragment"
    }

    @JvmStatic
    fun validateScheme(uri: URI) {
        val scheme = uri.scheme?.lowercase() ?: throw WeSurveyException.invalidUrl()
        if (scheme != "https") {
            throw WeSurveyException.unsupportedScheme()
        }
    }
}

class WeSurveyAllowlist(surveyUrl: String, extraHosts: List<String>) {
    private val hosts: Set<String> = buildSet {
        URI(surveyUrl).host?.lowercase()?.takeIf { it.isNotEmpty() }?.let { add(it) }
        extraHosts.forEach { raw ->
            raw.trim().lowercase().takeIf { it.isNotEmpty() }?.let { add(it) }
        }
    }

    fun errorIfBlocked(url: String): WeSurveyException? {
        val uri = runCatching { URI(url) }.getOrNull() ?: return WeSurveyException.invalidUrl()
        val scheme = uri.scheme?.lowercase() ?: return WeSurveyException.invalidUrl()
        if (scheme == "about" || scheme == "blob") {
            return null
        }
        if (scheme != "https") {
            return WeSurveyException.unsupportedScheme()
        }
        val host = uri.host?.lowercase() ?: return WeSurveyException.hostNotAllowed()
        if (!hosts.contains(host)) {
            return WeSurveyException.hostNotAllowed()
        }
        return null
    }

    /**
     * 校验定位与音视频权限请求的来源，严格要求 HTTPS 且域名在白名单内，
     * 不放行 `about:` / `blob:` 等无独立权威域的协议。
     */
    fun errorIfOriginBlocked(origin: String): WeSurveyException? {
        val uri = runCatching { URI(origin) }.getOrNull() ?: return WeSurveyException.invalidUrl()
        val scheme = uri.scheme?.lowercase() ?: return WeSurveyException.invalidUrl()
        if (scheme != "https") {
            return WeSurveyException.unsupportedScheme()
        }
        val host = uri.host?.lowercase() ?: return WeSurveyException.hostNotAllowed()
        if (!hosts.contains(host)) {
            return WeSurveyException.hostNotAllowed()
        }
        return null
    }
}
