// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AvaCore",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "AvaCore", targets: ["AvaCore"]),
        .executable(name: "ava", targets: ["AvaCLI"]),
    ],
    targets: [
        // Built by Vendor/build.sh, not checked in.
        .binaryTarget(name: "CEncoders", path: "Frameworks/CEncoders.xcframework"),
        .target(name: "AvaCore", dependencies: ["CEncoders"]),
        .executableTarget(name: "AvaCLI", dependencies: ["AvaCore"]),
        .testTarget(name: "AvaCoreTests", dependencies: ["AvaCore"]),
    ]
)
