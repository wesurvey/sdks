enum WeSurveyPresentationMode { halfSheet, fullScreen }

class WeSurveyConfiguration {
  const WeSurveyConfiguration({
    this.presentationMode = WeSurveyPresentationMode.halfSheet,
    this.portraitHeightFraction = 0.8,
    this.landscapeWidthFraction = 0.5,
    this.dismissOnSubmit = true,
    this.dismissOnBackdrop = true,
    this.extraAllowedHosts = const <String>[],
  });

  final WeSurveyPresentationMode presentationMode;
  final double portraitHeightFraction;
  final double landscapeWidthFraction;
  final bool dismissOnSubmit;
  final bool dismissOnBackdrop;
  final List<String> extraAllowedHosts;

  Map<String, Object?> toMap() => <String, Object?>{
        'presentationMode': presentationMode == WeSurveyPresentationMode.fullScreen
            ? 'fullScreen'
            : 'halfSheet',
        'portraitHeightFraction': portraitHeightFraction,
        'landscapeWidthFraction': landscapeWidthFraction,
        'dismissOnSubmit': dismissOnSubmit,
        'dismissOnBackdrop': dismissOnBackdrop,
        'extraAllowedHosts': extraAllowedHosts,
      };
}
