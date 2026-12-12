// swift-tools-version:5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import class Foundation.ProcessInfo
import struct Foundation.URL
import PackageDescription

/// This reads extra Swift compiler conditions from `CI.xcconfig`, `Local.xcconfig`, and
/// `TUIST_SWIFT_CONDITIONS`.
var additionalCompilerFlags: [PackageDescription.SwiftSetting] = {
    let ciConfig = try? String(
        contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("CI.xcconfig")
    )

    let localConfig = try? String(
        contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Local.xcconfig")
    )

    // We split the capture group by space and remove any special flags, such as $(inherited).
    let configFlags = (ciConfig ?? localConfig)?
        .firstMatch(of: #/^SWIFT_ACTIVE_COMPILATION_CONDITIONS *= *(.*)$/#.anchorsMatchLineEndings())?
        .output
        .1
        .split(whereSeparator: \.isWhitespace)
        .filter { !$0.isEmpty && !$0.hasPrefix("$") }
        ?? []

    let environmentFlags = ProcessInfo.processInfo.environment["TUIST_SWIFT_CONDITIONS"]?
        .split(whereSeparator: \.isWhitespace)
        .filter { !$0.isEmpty }
        ?? []

    var flags: [String] = []
    for flag in configFlags + environmentFlags {
        let flag = String(flag)
        guard !flags.contains(flag) else { continue }
        flags.append(flag)
    }

    return flags.map { .define($0) }
}()

var ciCompilerFlags: [PackageDescription.SwiftSetting] = [
    // REPLACE_WITH_DEFINES_HERE
]

// See https://github.com/RevenueCat/purchases-ios/pull/2989
// #if os(visionOS) can't really be used in Xcode 13, so we use this instead.
let visionOSSetting: SwiftSetting = .define("VISION_OS", .when(platforms: [.visionOS]))

let package = Package(
    name: "RevenueCat",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v10_15),
        .watchOS("6.2"),
        .tvOS(.v13),
        .iOS(.v13),
        .visionOS(.v1)
    ],
    products: [
        .library(name: "RevenueCat",
                 targets: ["RevenueCat"])
    ],
    targets: [
        .target(name: "RevenueCat",
                path: "Sources",
                exclude: ["Info.plist", "LocalReceiptParsing/ReceiptParser-only-files"],
                resources: [
                    .copy("../Sources/PrivacyInfo.xcprivacy")
                ],
                swiftSettings: [visionOSSetting] + ciCompilerFlags + additionalCompilerFlags)
    ]
)
