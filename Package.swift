// swift-tools-version: 6.1

import PackageDescription

let package = Package(
    name: "MacExplorerNative",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "MacExplorer", targets: ["MacExplorer"])
    ],
    targets: [
        .executableTarget(
            name: "MacExplorer",
            path: "Sources/MacExplorer"
        ),
        .testTarget(
            name: "MacExplorerTests",
            dependencies: ["MacExplorer"],
            path: "Tests/MacExplorerTests"
        )
    ]
)
