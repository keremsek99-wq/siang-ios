// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SiangKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SiangKit", targets: ["SiangKit"])
    ],
    targets: [
        .target(name: "SiangKit", resources: [.copy("Resources/l10n")]),
        .testTarget(name: "SiangKitTests", dependencies: ["SiangKit"])
    ]
)
