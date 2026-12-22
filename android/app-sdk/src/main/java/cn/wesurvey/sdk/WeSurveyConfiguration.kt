package cn.wesurvey.sdk

enum class WeSurveyPresentationMode {
    HalfSheet,
    FullScreen,
}

data class WeSurveyConfiguration @JvmOverloads constructor(
    val presentationMode: WeSurveyPresentationMode = WeSurveyPresentationMode.HalfSheet,
    val portraitHeightFraction: Double = WeSurveyFraction.DEFAULT_PORTRAIT,
    val landscapeWidthFraction: Double = WeSurveyFraction.DEFAULT_LANDSCAPE,
    val dismissOnSubmit: Boolean = true,
    val dismissOnBackdrop: Boolean = true,
    val extraAllowedHosts: List<String> = emptyList(),
) {
    val clampedPortraitFraction: Double
        get() = WeSurveyFraction.clampPortrait(portraitHeightFraction)

    val clampedLandscapeFraction: Double
        get() = WeSurveyFraction.clampLandscape(landscapeWidthFraction)
}

object WeSurveyFraction {
    const val DEFAULT_PORTRAIT = 0.8
    const val MIN_PORTRAIT = 0.4
    const val MAX_PORTRAIT = 0.8
    const val DEFAULT_LANDSCAPE = 0.5
    const val MIN_LANDSCAPE = 0.5
    const val MAX_LANDSCAPE = 0.8

    @JvmStatic
    fun clampPortrait(value: Double): Double = value.coerceIn(MIN_PORTRAIT, MAX_PORTRAIT)

    @JvmStatic
    fun clampLandscape(value: Double): Double = value.coerceIn(MIN_LANDSCAPE, MAX_LANDSCAPE)
}
