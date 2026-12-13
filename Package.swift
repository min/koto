// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Koto",
    platforms: [.iOS(.v26), .tvOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "Koto", targets: ["Koto"]),
        .library(name: "KotoUI", targets: ["KotoUI"]),
    ],
    targets: [
        .target(name: "Koto"),
        .target(name: "KotoUI", dependencies: ["Koto"]),
        .testTarget(name: "KotoTests", dependencies: ["Koto"], resources: [.copy("Fixtures")]),
        .testTarget(name: "KotoUITests", dependencies: ["KotoUI"]),
    ],
    swiftLanguageModes: [.v6]
)
