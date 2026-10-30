// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Control",
    platforms: [
        .macOS(.v15)
    ],
    targets: [
        .executableTarget(
            name: "Control",
            path: "Sources/Control"
        )
    ]
)
