// swift-tools-version:6.0

import PackageDescription

let package = Package(
    name: "xtool-core",
    platforms: [
        .iOS("14.0"),
        .macOS("11.0"),
    ],
    products: [
        .library(
            name: "Superutils",
            targets: ["Superutils"]
        ),
        .library(
            name: "SuperutilsTestSupport",
            targets: ["SuperutilsTestSupport"]
        ),
        .library(
            name: "ProtoCodable",
            targets: ["ProtoCodable"]
        ),
        .library(
            name: "SignerSupport",
            targets: ["SignerSupport"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/pointfreeco/swift-concurrency-extras.git", from: "1.3.0"),
    ],
    targets: [
        .target(
            name: "ProtoCodable",
            dependencies: [
                .product(name: "ConcurrencyExtras", package: "swift-concurrency-extras"),
            ]
        ),
        .target(name: "Superutils"),
        .target(name: "SignerSupport"),
        .target(name: "SuperutilsTestSupport"),
        .testTarget(
            name: "ProtoCodableTests",
            dependencies: ["ProtoCodable", "SuperutilsTestSupport"]
        ),
    ]
)

// Each library has two implementations:
// - `<name>System`: a system library, found via pkg-config.
// - `<name>`: a prebuilt XCFramework.
// The `<name>` product vends a `<name>Wrapper` target that depends on the right one
// for the *destination* platform. We can't pick based on the host (i.e. with `#if os(...)`)
// since the host may be cross-compiling, e.g. building for macOS from Linux.

let binaryPlatforms: [Platform] = [.macOS, .macCatalyst, .iOS, .tvOS, .watchOS, .visionOS, .driverKit]
let systemPlatforms: [Platform] = [.linux, .windows, .android]

// Set XTL_SYSTEM_LIBRARIES=1 to use system libraries on all platforms (including Darwin.)
let useSystemLibrariesEverywhere = Context.environment["XTL_SYSTEM_LIBRARIES"] == "1"

struct Library {
    var name: String
    var pkgConfig: String
    var apt: [String]
    var url: String
    var checksum: String
}

let libraries: [Library] = [
    Library(
        name: "OpenSSL",
        pkgConfig: "openssl",
        apt: ["libssl-dev"],
        url: "https://github.com/krzyzanowskim/OpenSSL/releases/download/3.3.2000/OpenSSL.xcframework.zip",
        checksum: "41d034ea1c075bfa74048e851358a550996c286de8230d1df39f137b06235c87"
    ),
    Library(
        name: "plist",
        pkgConfig: "libplist-2.0",
        apt: ["libplist-dev"],
        url: "https://github.com/xtool-org/xtool-libs/releases/download/1.0.0/plist.xcframework.zip",
        checksum: "b71d1b2c86880cd2c8f353c6357c6d610849a2b461855ae782922720a0ecce3e"
    ),
    Library(
        name: "usbmuxd",
        pkgConfig: "libusbmuxd-2.0",
        apt: ["libusbmuxd-dev"],
        url: "https://github.com/xtool-org/xtool-libs/releases/download/1.0.0/usbmuxd.xcframework.zip",
        checksum: "9afdc82607c4339e19f31a487fe042ebee778040e805380704c5d89fb2a99081"
    ),
    Library(
        name: "libimobiledeviceGlue",
        pkgConfig: "libimobiledevice-glue-1.0",
        apt: ["libimobiledevice-dev"],
        url: "https://github.com/xtool-org/xtool-libs/releases/download/1.0.0/libimobiledeviceGlue.xcframework.zip",
        checksum: "227c43c1d7db213f3f75d8cdb0bba873321151ff80c2afd5217982642a2810e1"
    ),
    Library(
        name: "libimobiledevice",
        pkgConfig: "libimobiledevice-1.0",
        apt: ["libimobiledevice-dev"],
        url: "https://github.com/xtool-org/xtool-libs/releases/download/1.0.0/libimobiledevice.xcframework.zip",
        checksum: "24c23d4ac43581e9bd6f3f198bade77d0ca928226b4a2230963162472828611f"
    ),
]

for library in libraries {
    let systemName = "\(library.name)System"
    let wrapperName = "\(library.name)Wrapper"

    package.products.append(.library(name: library.name, targets: [wrapperName]))

    package.targets.append(.systemLibrary(
        name: systemName,
        pkgConfig: library.pkgConfig,
        providers: [.apt(library.apt)]
    ))

    let wrapperDependencies: [Target.Dependency]
    if useSystemLibrariesEverywhere {
        wrapperDependencies = [.target(name: systemName)]
    } else {
        package.targets.append(.binaryTarget(
            name: library.name,
            url: library.url,
            checksum: library.checksum
        ))
        wrapperDependencies = [
            .target(name: library.name, condition: .when(platforms: binaryPlatforms)),
            .target(name: systemName, condition: .when(platforms: systemPlatforms)),
        ]
    }

    package.targets.append(.target(
        name: wrapperName,
        dependencies: wrapperDependencies
    ))
}
