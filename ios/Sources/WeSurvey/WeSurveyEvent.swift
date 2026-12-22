import Foundation

/// 原生收到的填答页事件。`type` 为协议字符串，未知 type 原样保留。
@objc public final class WeSurveyEvent: NSObject {
    @objc public let type: String
    @objc public let payload: [String: Any]

    @objc public init(type: String, payload: [String: Any] = [:]) {
        self.type = type
        self.payload = payload
        super.init()
    }

    @objc public var answerHash: String? {
        payload["answer_hash"] as? String
    }

    @objc public var autoClose: Bool {
        if let value = payload["auto_close"] as? Bool {
            return value
        }
        if let number = payload["auto_close"] as? NSNumber {
            return number.boolValue
        }
        return true
    }

    @objc public var reason: String? {
        payload["reason"] as? String
    }

    @objc public var errorCode: String? {
        payload["code"] as? String
    }

    public static func parse(_ object: Any) -> WeSurveyEvent? {
        let jsonObject: Any
        if let string = object as? String, let data = string.data(using: .utf8),
           let parsed = try? JSONSerialization.jsonObject(with: data) {
            jsonObject = parsed
        } else {
            jsonObject = object
        }
        guard let dict = jsonObject as? [String: Any],
              dict["source"] as? String == "wesurvey",
              intValue(dict["version"]) == 1,
              let type = dict["type"] as? String else {
            return nil
        }
        let payload = dict["payload"] as? [String: Any] ?? [:]
        return WeSurveyEvent(type: type, payload: payload)
    }

    /// WKWebView `postMessage` 把 JS number 编成 NSNumber，不能只用 `as? Int`。
    private static func intValue(_ value: Any?) -> Int? {
        if let number = value as? Int {
            return number
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        return nil
    }
}
