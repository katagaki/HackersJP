// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "HNKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "HNKit", targets: ["HNKit"])
    ],
    targets: [
        .target(name: "HNKit"),
        .testTarget(name: "HNKitTests", dependencies: ["HNKit"])
    ]
)
