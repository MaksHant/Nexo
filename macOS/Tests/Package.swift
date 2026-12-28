// swift-tools-version: 6.0
// The Mac app's tests: run `swift test` here (macOS/Tests). The logic the app keeps apart from its UI (calls, phone
// notifications, the edge push, transfers, drag and drop, screen time, Pro mirroring, the transport) builds as one module
// from links to the app's own files (Sources/AirBridgeCore) and is checked in Tests/AirBridgeTests. The app itself still
// builds from AirBridge.xcodeproj.
import PackageDescription

let package = Package(
    name: "NexoTests",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "NexoCore", swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "NexoTests", dependencies: ["NexoCore"], path: "NexoTests",
                    swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
