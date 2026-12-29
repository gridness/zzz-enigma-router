// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ZZZEnigmaRouter",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "ZZZEnigmaCore", targets: ["ZZZEnigmaCore"]),
        .executable(name: "ZZZEnigmaRouter", targets: ["ZZZEnigmaRouterApp"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle.git", from: "2.7.0")
    ],
    targets: [
        .target(
            name: "ZZZEnigmaCore",
            resources: [
                .copy("Resources/enigma-points.json")
            ]
        ),
        .executableTarget(
            name: "ZZZEnigmaRouterApp",
            dependencies: [
                "ZZZEnigmaCore",
                .product(name: "Sparkle", package: "Sparkle")
            ],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("Vision"),
                .linkedFramework("Accelerate"),
                .linkedFramework("Carbon")
            ]
        ),
        .testTarget(
            name: "ZZZEnigmaCoreTests",
            dependencies: ["ZZZEnigmaCore"]
        )
    ]
)
