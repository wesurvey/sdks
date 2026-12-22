import UIKit

@objc public final class WeSurveySession: NSObject {
    @objc public private(set) var isPresented: Bool = false

    var onEvent: ((WeSurveyEvent) -> Void)?
    var configuration = WeSurveyConfiguration()
    var panel: WeSurveyPanelController?
    private var didEmitDismissed = false

    @objc public func dismiss() {
        dismiss(reason: "host")
    }

    func dismiss(reason: String) {
        guard isPresented else { return }
        isPresented = false
        WeSurvey.clearCurrent(self)
        let finish: () -> Void = { [weak self] in
            self?.emit(WeSurveyEvent(type: "dismissed", payload: ["reason": reason]))
        }
        if let panel, panel.presentingViewController != nil {
            panel.dismiss(animated: true, completion: finish)
        } else {
            finish()
        }
    }

    func emit(_ event: WeSurveyEvent) {
        if event.type == "dismissed" {
            if didEmitDismissed { return }
            didEmitDismissed = true
        }
        DispatchQueue.main.async { [weak self] in
            self?.onEvent?(event)
        }
    }

    func handleBridgeEvent(_ event: WeSurveyEvent) {
        emit(event)
        if event.type == "submitted", configuration.dismissOnSubmit, event.autoClose {
            dismiss(reason: "submitted")
        }
    }

    func markPresented() {
        isPresented = true
    }

    func resetPresented() {
        isPresented = false
    }
}
