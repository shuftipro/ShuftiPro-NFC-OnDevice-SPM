// swift-tools-version:5.9

import PackageDescription

let frameworkRepo = "ShuftiPro-NFC-OnDevice-SPM"
let version = "1.0.1"

// ShuftiPro.framework built WITH ShuftiOfflineKit (Podfile ON_DEVICE = true).
let frameworkZip = "ShuftiPro.xcframework.zip"
let checksumValue = "af9feade6eff05f3dc06434c856f801f88c9e7514d24a603087d4ff29765c46c" // swift package compute-checksum ShuftiPro.xcframework.zip

// ShuftiOfflineKit 1.0.4 (from ShuftiPro-Onsite-OnDevice), the exact version ShuftiPro was compiled
// against. ShuftiPro.framework loads it at runtime (@rpath/ShuftiOfflineKit.framework), so it
// must be embedded in the client app.
let offlineKitZip = "ShuftiOfflineKit.xcframework.zip"
let offlineKitChecksum = "2fce0899901c1063d29b715ce773413f92b6a711e3690aa22932112b8e266780" // swift package compute-checksum ShuftiOfflineKit.xcframework.zip

let package = Package(
    name: "ShuftiPro-NFC-OnDevice-SPM",
    platforms: [
        .iOS("15.5")
    ],
    products: [
        .library(
            name: "ShuftiPro",
            // ShuftiOfflineKit and ShuftiProNFCDependencies (OpenSSL, Lottie) make Xcode embed the
            // frameworks that ShuftiPro.framework loads at runtime in the client app.
            targets: ["ShuftiPro", "ShuftiOfflineKit", "ShuftiProNFCDependencies"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/shuftipro/shufti-nfc-spm-dependencies.git", exact: "1.1.1")
    ],
    targets: [
        .binaryTarget(
            name: "ShuftiPro",
            url: "https://github.com/shuftipro/\(frameworkRepo)/releases/download/\(version)/\(frameworkZip)",
            checksum: checksumValue
        ),
        .binaryTarget(
            name: "ShuftiOfflineKit",
            url: "https://github.com/shuftipro/\(frameworkRepo)/releases/download/\(version)/\(offlineKitZip)",
            checksum: offlineKitChecksum
        ),
        .target(
            name: "ShuftiProNFCDependencies",
            dependencies: [
                .product(name: "ShuftiNFCDependencies", package: "shufti-nfc-spm-dependencies")
            ],
            path: "Sources/ShuftiProNFCDependencies"
        )
    ]
)
