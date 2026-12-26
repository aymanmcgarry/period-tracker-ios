// swift-tools-version:5.9
// Only for running the date rules' tests without a Mac: swift test
import PackageDescription

let package = Package(
    name: "CycleCore",
    targets: [
        .target(name: "CycleCore", path: "Shared/Core"),
        .testTarget(name: "CycleCoreTests", dependencies: ["CycleCore"], path: "CoreTests"),
    ]
)
