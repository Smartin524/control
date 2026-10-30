// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Control",
    platforms: [
        .macOS("15.0")
    ],
    targets: [
        .executableTarget(
            name: "Control",
            path: "Sources/Control"
        )
    ]
)
