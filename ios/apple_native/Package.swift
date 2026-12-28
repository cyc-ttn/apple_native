// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "apple_native",
    platforms: [
        .iOS("26.0")
    ],
    products: [
        .library(name: "apple-native", targets: ["apple_native"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(url: "https://github.com/SVGKit/SVGKit.git", from: "3.0.0"),
        // SVGKit 3.0.0 accepts CocoaLumberjack 3.10+, which needs iOS 15 while
        // SVGKit's target declares iOS 9, so Xcode rejects the build (#80).
        // Remove once SVGKit tags a release that carries its own cap.
        .package(url: "https://github.com/CocoaLumberjack/CocoaLumberjack.git", "3.7.0"..<"3.10.0")
    ],
    targets: [
        .target(
            name: "apple_native",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "SVGKit", package: "SVGKit"),
                // Listed so SwiftPM applies the cap above; unused deps are ignored.
                .product(name: "CocoaLumberjack", package: "CocoaLumberjack")
            ],
            path: "Sources/apple_native",
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
