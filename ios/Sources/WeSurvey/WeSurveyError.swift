import Foundation

/// 跨语言错误码，与 protocol/README.md 一致。
@objc public final class WeSurveyError: NSObject, LocalizedError {
    @objc public static let domain = "cn.wesurvey.sdk"

    @objc public let code: String
    @objc public let errorDescription: String?

    public init(code: String, message: String) {
        self.code = code
        self.errorDescription = message
        super.init()
    }

    @objc public static let invalidURL = WeSurveyError(code: "invalid_url", message: "Survey URL is invalid.")
    @objc public static let unsupportedScheme = WeSurveyError(code: "unsupported_scheme", message: "Only https URLs are allowed.")
    @objc public static let hostNotAllowed = WeSurveyError(code: "host_not_allowed", message: "Navigation host is not allowlisted.")
    @objc public static let alreadyPresented = WeSurveyError(code: "already_presented", message: "A WeSurvey session is already presented.")
    @objc public static let missingPresenter = WeSurveyError(code: "missing_presenter", message: "Presenter view controller is required.")
    @objc public static let loadFailed = WeSurveyError(code: "load_failed", message: "Survey page failed to load.")

    public var asNSError: NSError {
        NSError(domain: WeSurveyError.domain, code: 1, userInfo: [
            NSLocalizedDescriptionKey: errorDescription ?? code,
            "code": code,
        ])
    }
}
