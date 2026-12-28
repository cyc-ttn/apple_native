// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "apple_native",
    platforms: [
        .macOS("26.0")
    ],
    products: [
        .library(name: "apple-native", targets: ["apple_native"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "apple_native",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            path: "Sources/apple_native",
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
