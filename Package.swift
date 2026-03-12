// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ManHourTracker",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "ManHourTracker", targets: ["ManHourTracker"])
    ],
    targets: [
        .executableTarget(
            name: "ManHourTracker"
        ),
        .testTarget(
            name: "ManHourTrackerTests",
            dependencies: [
                "ManHourTracker"
            ]
        )
    ]
)
