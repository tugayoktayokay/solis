// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Solis",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "SolisCore", targets: ["SolisCore"]),
        .executable(name: "Solis", targets: ["SolisApp"])
    ],
    targets: [
        .target(
            name: "SolisCore",
            path: "Sources/SolisCore"
        ),
        .executableTarget(
            name: "SolisApp",
            dependencies: ["SolisCore"],
            path: "Sources/SolisApp"
        ),
        .testTarget(
            name: "SolisCoreTests",
            dependencies: ["SolisCore"],
            path: "Tests/SolisCoreTests"
        )
    ]
)
