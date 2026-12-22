package cn.wesurvey.sdk

class WeSurveyException(val code: String, message: String) : RuntimeException(message) {
    companion object {
        const val INVALID_URL = "invalid_url"
        const val UNSUPPORTED_SCHEME = "unsupported_scheme"
        const val HOST_NOT_ALLOWED = "host_not_allowed"
        const val ALREADY_PRESENTED = "already_presented"
        const val MISSING_PRESENTER = "missing_presenter"
        const val LOAD_FAILED = "load_failed"

        @JvmStatic
        fun invalidUrl(): WeSurveyException = WeSurveyException(INVALID_URL, "Survey URL is invalid.")

        @JvmStatic
        fun unsupportedScheme(): WeSurveyException =
            WeSurveyException(UNSUPPORTED_SCHEME, "Only https URLs are allowed.")

        @JvmStatic
        fun hostNotAllowed(): WeSurveyException =
            WeSurveyException(HOST_NOT_ALLOWED, "Navigation host is not allowlisted.")

        @JvmStatic
        fun alreadyPresented(): WeSurveyException =
            WeSurveyException(ALREADY_PRESENTED, "A WeSurvey session is already presented.")

        @JvmStatic
        fun missingPresenter(): WeSurveyException =
            WeSurveyException(MISSING_PRESENTER, "Activity is required.")

        @JvmStatic
        fun loadFailed(detail: String): WeSurveyException =
            WeSurveyException(LOAD_FAILED, detail)
    }
}
