// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BuatRecord",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "BuatRecord", targets: ["BuatRecord"])
    ],
    targets: [
        .executableTarget(
            name: "BuatRecord",
            path: "Sources"
        )
    ]
)
