// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "QuadPaySDK",
    platforms: [.iOS("15.6")],
    products: [
        .library(name: "QuadPaySDK", targets: ["QuadPaySDK", "QuadPayObjC"])
    ],
    targets: [
        // Objective-C: checkout view controllers, models and gateway message parsing
        .target(
            name: "QuadPayObjC",
            path: "Sources/QuadPayObjC"
        ),
        // Swift: payment widgets, configuration, networking and bundled resources
        .target(
            name: "QuadPaySDK",
            dependencies: ["QuadPayObjC"],
            path: "Sources/QuadPaySDK",
            exclude: ["QuadPaySDK.h", "Configuration/QuadPaySDKDevelopment.plist"],
            resources: [
                .process("Media.xcassets"),
                .copy("www"),
                .copy("Font"),
                .process("Configuration/QuadPaySDKProduction.plist")
            ]
        ),
        // Objective-C unit tests
        .testTarget(
            name: "QuadPayObjCTests",
            dependencies: ["QuadPayObjC"],
            path: "Tests/QuadPayObjCTests"
        )
    ]
)
