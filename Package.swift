// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CapgoCapacitorOcr",
    platforms: [.iOS(.v16)],
    products: [
        .library(
            name: "CapgoCapacitorOcr",
            targets: ["OcrPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor.git", from: "9.0.0")
    ],
    targets: [
        .target(
            name: "OcrPlugin",
            dependencies: [
                .product(name: "Capacitor", package: "capacitor")
            ],
            path: "ios/Sources/OcrPlugin"),
        .testTarget(
            name: "OcrPluginTests",
            dependencies: ["OcrPlugin"],
            path: "ios/Tests/OcrPluginTests")
    ]
)
