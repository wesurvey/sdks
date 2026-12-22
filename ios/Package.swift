// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "WeSurvey",
    platforms: [
        .iOS(.v13),
    ],
    products: [
        .library(name: "WeSurvey", targets: ["WeSurvey"]),
    ],
    targets: [
        .target(
            name: "WeSurvey",
            path: "Sources/WeSurvey"
        ),
        .testTarget(
            name: "WeSurveyTests",
            dependencies: ["WeSurvey"],
            path: "Tests/WeSurveyTests"
        ),
    ]
)
