import XCTest
@testable import WeSurvey

final class WeSurveyTests: XCTestCase {
    private func fixturesURL() throws -> URL {
        let thisFile = URL(fileURLWithPath: #filePath)
        // Tests/WeSurveyTests/WeSurveyTests.swift -> packages/sdks/protocol/fixtures
        let fixtures = thisFile
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("protocol/fixtures")
        guard FileManager.default.fileExists(atPath: fixtures.path) else {
            throw NSError(domain: "WeSurveyTests", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Fixtures not found at \(fixtures.path)",
            ])
        }
        return fixtures
    }

    private func loadJSON(_ relativePath: String) throws -> [String: Any] {
        let url = try fixturesURL().appendingPathComponent(relativePath)
        let data = try Data(contentsOf: url)
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NSError(domain: "WeSurveyTests", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Invalid JSON at \(url.path)",
            ])
        }
        return object
    }

    func testClampMatchesSharedFixtures() throws {
        let fixture = try loadJSON("clamp-cases.json")
        let portrait = try XCTUnwrap(fixture["portrait"] as? [[String: Any]])
        for item in portrait {
            let input = try XCTUnwrap((item["input"] as? NSNumber)?.doubleValue)
            let expected = try XCTUnwrap((item["expected"] as? NSNumber)?.doubleValue)
            XCTAssertEqual(WeSurveyFraction.clampPortrait(CGFloat(input)), CGFloat(expected), accuracy: 1e-9)
        }
        let landscape = try XCTUnwrap(fixture["landscape"] as? [[String: Any]])
        for item in landscape {
            let input = try XCTUnwrap((item["input"] as? NSNumber)?.doubleValue)
            let expected = try XCTUnwrap((item["expected"] as? NSNumber)?.doubleValue)
            XCTAssertEqual(WeSurveyFraction.clampLandscape(CGFloat(input)), CGFloat(expected), accuracy: 1e-9)
        }
    }

    func testURLCasesMatchSharedFixtures() throws {
        let fixture = try loadJSON("url-cases.json")
        let cases = try XCTUnwrap(fixture["cases"] as? [[String: Any]])
        for item in cases {
            let name = item["name"] as? String ?? ""
            let input = try XCTUnwrap(item["input"] as? String)
            if let expectedError = item["error"] as? String {
                guard let url = URL(string: input), !input.isEmpty else {
                    XCTAssertEqual(expectedError, WeSurveyError.invalidURL.code, name)
                    continue
                }
                do {
                    try WeSurveyURL.validateScheme(url)
                    _ = try WeSurveyURL.appendingSDKQuery(url)
                    XCTFail("\(name): expected error \(expectedError)")
                } catch let error as WeSurveyError {
                    XCTAssertEqual(error.code, expectedError, name)
                }
            } else {
                let expected = try XCTUnwrap(item["expected"] as? String)
                let url = try XCTUnwrap(URL(string: input), name)
                try WeSurveyURL.validateScheme(url)
                let once = try WeSurveyURL.appendingSDKQuery(url)
                XCTAssertEqual(once.absoluteString, expected, name)
                let twice = try WeSurveyURL.appendingSDKQuery(once)
                XCTAssertEqual(twice.absoluteString, expected, "\(name) (idempotent)")
            }
        }
    }

    func testAllowlistMatchesSharedFixtures() throws {
        let fixture = try loadJSON("allowlist-cases.json")
        let surveyURL = try XCTUnwrap(URL(string: try XCTUnwrap(fixture["surveyUrl"] as? String)))
        let extra = try XCTUnwrap(fixture["extraAllowedHosts"] as? [String])
        let allowlist = WeSurveyAllowlist(surveyURL: surveyURL, extraHosts: extra)
        let cases = try XCTUnwrap(fixture["cases"] as? [[String: Any]])
        for item in cases {
            let name = item["name"] as? String ?? ""
            let url = try XCTUnwrap(URL(string: try XCTUnwrap(item["url"] as? String)), name)
            let actual = allowlist.errorIfBlocked(url)
            if let expectedError = item["error"] as? String {
                XCTAssertEqual(actual?.code, expectedError, name)
            } else {
                XCTAssertNil(actual, name)
            }
        }
    }

    func testParseGoldenEvents() throws {
        for name in ["loaded", "submitted", "dismissed", "failed"] {
            let dict = try loadJSON("events/\(name).json")
            let event = WeSurveyEvent.parse(dict)
            XCTAssertNotNil(event, name)
            XCTAssertEqual(event?.type, name, name)
            if name == "submitted" {
                XCTAssertEqual(event?.answerHash, "ab12")
                XCTAssertEqual(event?.autoClose, true)
            }
            if name == "dismissed" {
                XCTAssertEqual(event?.reason, "user")
            }
            if name == "failed" {
                XCTAssertEqual(event?.errorCode, "load_failed")
            }
        }

        let keepOpen = WeSurveyEvent.parse([
            "source": "wesurvey",
            "version": NSNumber(value: 1),
            "type": "submitted",
            "payload": ["auto_close": NSNumber(value: false)],
        ] as [String: Any])
        XCTAssertEqual(keepOpen?.autoClose, false)

        XCTAssertNil(WeSurveyEvent.parse(["source": "other", "version": 1, "type": "loaded"]))
        XCTAssertEqual(
            WeSurveyEvent.parse(["source": "wesurvey", "version": NSNumber(value: 1), "type": "unknown_future"])?.type,
            "unknown_future"
        )
    }

    func testURLRejectsMissingHostAndAllowlistTrimsEntries() throws {
        for input in ["https:///path", "https:foo"] {
            let url = try XCTUnwrap(URL(string: input), input)
            XCTAssertThrowsError(try WeSurveyURL.validateScheme(url), input) { error in
                XCTAssertEqual((error as? WeSurveyError)?.code, WeSurveyError.invalidURL.code, input)
            }
            XCTAssertThrowsError(try WeSurveyURL.appendingSDKQuery(url), input) { error in
                XCTAssertEqual((error as? WeSurveyError)?.code, WeSurveyError.invalidURL.code, input)
            }
        }

        let surveyURL = try XCTUnwrap(URL(string: "https://survey.example.com/s/abc"))
        let allowlist = WeSurveyAllowlist(surveyURL: surveyURL, extraHosts: ["  Static.Example.COM  ", "", "   "])
        XCTAssertEqual(allowlist.hosts, Set(["survey.example.com", "static.example.com"]))
        XCTAssertNil(allowlist.errorIfBlocked(try XCTUnwrap(URL(string: "https://static.example.com/a"))))
    }
}
