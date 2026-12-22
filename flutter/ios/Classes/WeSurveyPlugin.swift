import Flutter
import UIKit

public class WeSurveyPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
    private var eventSink: FlutterEventSink?
    private var session: WeSurveySession?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "cn.wesurvey/sdk", binaryMessenger: registrar.messenger())
        let events = FlutterEventChannel(name: "cn.wesurvey/sdk/events", binaryMessenger: registrar.messenger())
        let instance = WeSurveyPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
        events.setStreamHandler(instance)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "present":
            present(call.arguments as? [String: Any], result: result)
        case "dismiss":
            session?.dismiss()
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func present(_ args: [String: Any]?, result: @escaping FlutterResult) {
        guard let presenter = WeSurveyPlugin.topViewController() else {
            result(FlutterError(code: "missing_presenter", message: "No UIViewController", details: nil))
            return
        }
        guard let urlString = args?["url"] as? String, let url = URL(string: urlString) else {
            result(FlutterError(code: "invalid_url", message: "Invalid URL", details: nil))
            return
        }
        let configuration = WeSurveyConfiguration()
        if args?["presentationMode"] as? String == "fullScreen" {
            configuration.presentationMode = .fullScreen
        }
        if let portrait = args?["portraitHeightFraction"] as? Double {
            configuration.portraitHeightFraction = CGFloat(portrait)
        }
        if let landscape = args?["landscapeWidthFraction"] as? Double {
            configuration.landscapeWidthFraction = CGFloat(landscape)
        }
        if let dismissOnSubmit = args?["dismissOnSubmit"] as? Bool {
            configuration.dismissOnSubmit = dismissOnSubmit
        }
        if let dismissOnBackdrop = args?["dismissOnBackdrop"] as? Bool {
            configuration.dismissOnBackdrop = dismissOnBackdrop
        }
        if let hosts = args?["extraAllowedHosts"] as? [String] {
            configuration.extraAllowedHosts = hosts
        }
        do {
            session = try WeSurvey.present(from: presenter, url: url, configuration: configuration) { [weak self] event in
                self?.eventSink?([
                    "type": event.type,
                    "payload": event.payload,
                ])
            }
            result(nil)
        } catch let error as WeSurveyError {
            result(FlutterError(code: error.code, message: error.errorDescription, details: nil))
        } catch {
            result(FlutterError(code: "load_failed", message: error.localizedDescription, details: nil))
        }
    }

    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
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
