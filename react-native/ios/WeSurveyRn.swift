import Foundation
import UIKit
import React

@objc(WeSurveyRn)
final class WeSurveyRn: RCTEventEmitter {
    private var session: WeSurveySession?

    override static func requiresMainQueueSetup() -> Bool {
        true
    }

    override func supportedEvents() -> [String]! {
        ["WeSurveyEvent"]
    }

    @objc(present:resolver:rejecter:)
    func present(
        options: NSDictionary,
        resolver: @escaping RCTPromiseResolveBlock,
        rejecter: @escaping RCTPromiseRejectBlock
    ) {
        DispatchQueue.main.async {
            guard let presenter = WeSurveyRn.topViewController() else {
                rejecter("missing_presenter", "No UIViewController", nil)
                return
            }
            guard let urlString = options["url"] as? String, let url = URL(string: urlString) else {
                rejecter("invalid_url", "Invalid URL", nil)
                return
            }
            let configuration = WeSurveyConfiguration()
            if options["presentationMode"] as? String == "fullScreen" {
                configuration.presentationMode = .fullScreen
            }
            if let portrait = options["portraitHeightFraction"] as? Double {
                configuration.portraitHeightFraction = CGFloat(portrait)
            }
            if let landscape = options["landscapeWidthFraction"] as? Double {
                configuration.landscapeWidthFraction = CGFloat(landscape)
            }
            if let dismissOnSubmit = options["dismissOnSubmit"] as? Bool {
                configuration.dismissOnSubmit = dismissOnSubmit
            }
            if let dismissOnBackdrop = options["dismissOnBackdrop"] as? Bool {
                configuration.dismissOnBackdrop = dismissOnBackdrop
            }
            if let hosts = options["extraAllowedHosts"] as? [String] {
                configuration.extraAllowedHosts = hosts
            } else if let hosts = options["extraAllowedHosts"] as? NSArray {
                configuration.extraAllowedHosts = hosts.compactMap { $0 as? String }
            }
            do {
                self.session = try WeSurvey.present(from: presenter, url: url, configuration: configuration) { [weak self] event in
                    self?.sendEvent(withName: "WeSurveyEvent", body: [
                        "type": event.type,
                        "payload": event.payload,
                    ])
                }
                resolver(nil)
            } catch let error as WeSurveyError {
                rejecter(error.code, error.errorDescription, error.asNSError)
            } catch {
                rejecter("load_failed", error.localizedDescription, error)
            }
        }
    }

    @objc(dismiss:rejecter:)
    func dismiss(resolver: @escaping RCTPromiseResolveBlock, rejecter: RCTPromiseRejectBlock) {
        DispatchQueue.main.async {
            self.session?.dismiss()
            resolver(nil)
        }
    }

    private static func topViewController() -> UIViewController? {
        let keyWindow: UIWindow?
        if #available(iOS 13.0, *) {
            keyWindow = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first { $0.activationState == .foregroundActive }?
                .windows
                .first { $0.isKeyWindow }
                ?? UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }
        } else {
            keyWindow = UIApplication.shared.windows.first { $0.isKeyWindow }
        }
        var controller = keyWindow?.rootViewController
        while let presented = controller?.presentedViewController {
            controller = presented
        }
        return controller
    }
}
