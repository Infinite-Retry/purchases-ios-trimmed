// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SizeProbe",
    platforms: [.iOS("18.0")],
    dependencies: [.package(name: "RevenueCat", path: "../..")],
    targets: [
        .executableTarget(
            name: "SizeProbe",
            dependencies: [.product(name: "RevenueCat", package: "RevenueCat")],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-dead_strip", "-Xlinker", "-ObjC"])]
        )
    ]
)
