import CoreGraphics
import Foundation

@objc public enum WeSurveyPresentationMode: Int {
    case halfSheet = 0
    case fullScreen = 1
}

@objc public final class WeSurveyConfiguration: NSObject {
    @objc public var presentationMode: WeSurveyPresentationMode = .halfSheet
    @objc public var portraitHeightFraction: CGFloat = WeSurveyFraction.defaultPortrait
    @objc public var landscapeWidthFraction: CGFloat = WeSurveyFraction.defaultLandscape
    @objc public var dismissOnSubmit: Bool = true
    @objc public var dismissOnBackdrop: Bool = true
    @objc public var extraAllowedHosts: [String] = []

    @objc override public init() {
        super.init()
    }

    public var clampedPortraitFraction: CGFloat {
        WeSurveyFraction.clampPortrait(portraitHeightFraction)
    }

    public var clampedLandscapeFraction: CGFloat {
        WeSurveyFraction.clampLandscape(landscapeWidthFraction)
    }
}

enum WeSurveyFraction {
    static let defaultPortrait: CGFloat = 0.8
    static let minPortrait: CGFloat = 0.4
    static let maxPortrait: CGFloat = 0.8
    static let defaultLandscape: CGFloat = 0.5
    static let minLandscape: CGFloat = 0.5
    static let maxLandscape: CGFloat = 0.8

    static func clampPortrait(_ value: CGFloat) -> CGFloat {
        min(max(value, minPortrait), maxPortrait)
    }

    static func clampLandscape(_ value: CGFloat) -> CGFloat {
        min(max(value, minLandscape), maxLandscape)
    }
}
