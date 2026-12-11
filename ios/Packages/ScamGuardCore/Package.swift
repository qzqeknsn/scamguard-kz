// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ScamGuardCore",
    defaultLocalization: "ru",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "ScamGuardCore", targets: ["ScamGuardCore"]),
    ],
    targets: [
        .target(
            name: "ScamGuardCore",
            resources: [.copy("Resources/model.json")]
        ),
        // Command-line checker: `swift run sgcheck "text"` or `swift run sgcheck --parity`.
        .executableTarget(name: "sgcheck", dependencies: ["ScamGuardCore"]),
        .testTarget(
            name: "ScamGuardCoreTests",
            dependencies: ["ScamGuardCore"],
            resources: [.copy("parity.json")]
        ),
    ]
)
