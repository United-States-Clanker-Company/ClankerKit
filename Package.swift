// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "ClankerKit",
    platforms: [.iOS(.v27)],
    products: [
        .library(
            name: "ClankerKit",
            targets: ["ClankerKit"]
        ),
    ],
    targets: [
        .target(
            name: "ClankerKit",
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
        ),
        .testTarget(
            name: "ClankerKitTests",
            dependencies: ["ClankerKit"],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ],
        ),
    ]
)
