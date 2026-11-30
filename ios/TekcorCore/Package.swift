// swift-tools-version:5.10
import PackageDescription

// TekcorCore: everything in tekcor that is plain logic (no screens).
// It builds and tests on Linux too, so it can be checked without a Mac.
let package = Package(
    name: "TekcorCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "TekcorCore", targets: ["TekcorCore"])],
    targets: [
        .target(name: "TekcorCore"),
        .testTarget(name: "TekcorCoreTests", dependencies: ["TekcorCore"]),
    ]
)
