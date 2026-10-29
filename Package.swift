// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Unslept",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Unslept",
            path: "Sources"
        ),
        .executableTarget(
            name: "UnsleptDaemon",
            path: "Daemon"
        )
    ]
)
