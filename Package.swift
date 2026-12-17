// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Pomodoor",
    platforms: [.macOS(.v14)],
    targets: [
        // Rules and the display's protocol. No interface, so it can be tested on its own.
        .target(name: "PomodoorCore"),
        .executableTarget(name: "Pomodoor", dependencies: ["PomodoorCore"]),
        .testTarget(name: "PomodoorCoreTests", dependencies: ["PomodoorCore"]),
    ]
)
