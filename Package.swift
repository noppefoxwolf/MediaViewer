// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

var products: [Product] = [
    .library(
        name: "MediaViewerCore",
        targets: ["MediaViewerCore"]
    ),
]

var targets: [Target] = [
    .target(
        name: "MediaViewerCore"
    ),
    .testTarget(
        name: "MediaViewerCoreTests",
        dependencies: [
            "MediaViewerCore",
        ]
    ),
]

#if !os(Linux)
products += [
    .library(
        name: "MediaViewer",
        targets: ["MediaViewer"]
    ),
    .library(
        name: "MediaViewerBuiltins",
        targets: ["MediaViewerBuiltins"]
    ),
    .library(
        name: "MediaViewerSwiftUI",
        targets: ["MediaViewerSwiftUI"]
    ),
]

targets += [
    .target(
        name: "MediaViewer",
        dependencies: [
            "MediaViewerCore",
        ],
        resources: [
            .copy("Resources/PrivacyInfo.xcprivacy")
        ]
    ),
    .target(
        name: "MediaViewerBuiltins",
        dependencies: [
            "MediaViewer",
            "MediaViewerCore",
        ]
    ),
    .target(
        name: "MediaViewerSwiftUI",
        dependencies: [
            "MediaViewer",
            "MediaViewerCore",
        ]
    ),
    .testTarget(
        name: "MediaViewerTests",
        dependencies: [
            "MediaViewer",
            "MediaViewerBuiltins",
            "MediaViewerCore",
            "MediaViewerSwiftUI",
        ]
    ),
]
#endif

let package = Package(
    name: "MediaViewer",
    platforms: [
        .iOS(.v17),
        .visionOS(.v2),
    ],
    products: products,
    dependencies: [
        /* No dependencies!! */
    ],
    targets: targets
)
