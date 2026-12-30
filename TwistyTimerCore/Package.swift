// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TwistyTimerCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "TwistyTimerCore",
            targets: ["TwistyTimerCore"]
        )
    ],
    targets: [
        .target(
            name: "TwistyTimerCore",
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .linkedLibrary("sqlite3")
            ]
        ),
        .testTarget(
            name: "TwistyTimerCoreTests",
            dependencies: ["TwistyTimerCore"]
        )
    ]
)
