import UIKit

@objc(WeSurvey)
public final class WeSurvey: NSObject {
    static var current: WeSurveySession?

    static func clearCurrent(_ session: WeSurveySession) {
        if current === session {
            current = nil
        }
    }

    /// 打开问卷。须在主线程调用，已有前台 Session 时抛出 `already_presented`。
    @discardableResult
    public static func present(
        from presenter: UIViewController,
        url: URL,
        configuration: WeSurveyConfiguration = WeSurveyConfiguration(),
        onEvent: ((WeSurveyEvent) -> Void)? = nil
    ) throws -> WeSurveySession {
        guard Thread.isMainThread else {
            throw WeSurveyError(code: WeSurveyError.loadFailed.code, message: "present must be called on the main thread.")
        }
        if current?.isPresented == true {
            throw WeSurveyError.alreadyPresented
        }
        guard presenter.viewIfLoaded?.window != nil,
              presenter.presentedViewController == nil,
              !presenter.isBeingDismissed else {
            throw WeSurveyError.missingPresenter
        }
        try WeSurveyURL.validateScheme(url)
        let prepared = try WeSurveyURL.appendingSDKQuery(url)
        let session = WeSurveySession()
        session.configuration = configuration
        session.onEvent = onEvent
        let allowlist = WeSurveyAllowlist(surveyURL: prepared, extraHosts: configuration.extraAllowedHosts)
        let panel = WeSurveyPanelController(surveyURL: prepared, allowlist: allowlist, configuration: configuration)
        panel.session = session
        session.panel = panel
        session.markPresented()
        current = session
        presenter.present(panel, animated: true) { [weak session, weak panel] in
            guard let session, let panel, session.isPresented, panel.presentingViewController == nil else {
                if let session, session.isPresented, panel?.presentingViewController == nil {
                    session.resetPresented()
                    WeSurvey.clearCurrent(session)
                    session.emit(WeSurveyEvent(type: "failed", payload: [
                        "code": WeSurveyError.missingPresenter.code,
                        "message": WeSurveyError.missingPresenter.errorDescription ?? WeSurveyError.missingPresenter.code,
                    ]))
                    session.emit(WeSurveyEvent(type: "dismissed", payload: ["reason": "error"]))
                }
                return
            }
        }
        return session
    }

    @objc(presentFrom:url:configuration:onEvent:error:)
    public static func present(
        from presenter: UIViewController?,
        url: URL?,
        configuration: WeSurveyConfiguration?,
        onEvent: ((WeSurveyEvent) -> Void)?,
        error: NSErrorPointer
    ) -> WeSurveySession? {
        guard let presenter else {
            error?.pointee = WeSurveyError.missingPresenter.asNSError
            return nil
        }
        guard let url else {
            error?.pointee = WeSurveyError.invalidURL.asNSError
            return nil
        }
        do {
            return try present(from: presenter, url: url, configuration: configuration ?? WeSurveyConfiguration(), onEvent: onEvent)
        } catch let surveyError as WeSurveyError {
            error?.pointee = surveyError.asNSError
            return nil
        } catch {
            return nil
        }
    }
}
