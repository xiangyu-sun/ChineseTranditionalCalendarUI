// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ChineseTranditionalCalendarUI",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10),
        .visionOS(.v1),
    ],
    products: [
        .library(
            name: "ChineseTranditionalCalendarUI",
            targets: ["ChineseTranditionalCalendarUI"]
        ),
    ],
    dependencies: [
        // Change to the URL before releasing a version: a package fetched by URL
        // can't use a path.
        .package(path: "../InkEffects"),
        .package(
            url: "https://github.com/xiangyu-sun/ChineseAstrologyCalendar.git",
            from: "4.4.0"
        ),
        .package(
            url: "https://github.com/pointfreeco/swift-snapshot-testing.git",
            from: "1.17.0"
        ),
    ],
    targets: [
        .target(
            name: "ChineseTranditionalCalendarUI",
            dependencies: ["ChineseAstrologyCalendar", "InkEffects"],
            resources: [.process("Resources/Localizable.xcstrings"), .process("Shaders")]
        ),
        .testTarget(
            name: "ChineseTranditionalCalendarUITests",
            dependencies: [
                "ChineseTranditionalCalendarUI",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
            ]
        ),
    ]
)
