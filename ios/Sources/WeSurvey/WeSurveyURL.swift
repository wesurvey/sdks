import Foundation

enum WeSurveyURL {
    static let queryName = "wesurvey_sdk"
    static let queryValue = "1"
    static let userAgentProduct = "WeSurveySDK/0.1.0"

    static func appendingSDKQuery(_ url: URL) throws -> URL {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let host = components.host, !host.isEmpty else {
            throw WeSurveyError.invalidURL
        }
        var items = components.queryItems ?? []
        items.removeAll { $0.name == queryName }
        items.append(URLQueryItem(name: queryName, value: queryValue))
        components.queryItems = items
        guard let result = components.url else {
            throw WeSurveyError.invalidURL
        }
        return result
    }

    static func validateScheme(_ url: URL) throws {
        guard let scheme = url.scheme?.lowercased() else {
            throw WeSurveyError.invalidURL
        }
        if scheme != "https" {
            throw WeSurveyError.unsupportedScheme
        }
        guard let host = url.host, !host.isEmpty else {
            throw WeSurveyError.invalidURL
        }
    }
}

struct WeSurveyAllowlist {
    let hosts: Set<String>

    init(surveyURL: URL, extraHosts: [String]) {
        var hosts = Set<String>()
        if let host = surveyURL.host?.lowercased(), !host.isEmpty {
            hosts.insert(host)
        }
        extraHosts.forEach { raw in
            let normalized = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !normalized.isEmpty {
                hosts.insert(normalized)
            }
        }
        self.hosts = hosts
    }

    func errorIfBlocked(_ url: URL) -> WeSurveyError? {
        guard let scheme = url.scheme?.lowercased() else {
            return WeSurveyError.invalidURL
        }
        if scheme == "about" || scheme == "blob" {
            return nil
        }
        if scheme != "https" {
            return WeSurveyError.unsupportedScheme
        }
        guard let host = url.host?.lowercased(), hosts.contains(host) else {
            return WeSurveyError.hostNotAllowed
        }
        return nil
    }
}
