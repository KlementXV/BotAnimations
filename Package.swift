// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BotAnimations",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "BotAnimations", targets: ["BotAnimations"])],
    targets: [
        .target(name: "BotAnimations"),
        .testTarget(name: "BotAnimationsTests", dependencies: ["BotAnimations"])
    ]
)
