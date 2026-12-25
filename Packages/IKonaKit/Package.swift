// swift-tools-version: 6.2

import PackageDescription

let mainActorByDefault: [SwiftSetting] = [.defaultIsolation(MainActor.self)]

let package = Package(
    name: "IKonaKit",
    defaultLocalization: "en",
    platforms: [.macOS("27.2")],
    products: [
        .library(name: "IKonaDomain", targets: ["IKonaDomain"]),
        .library(name: "IKonaApplication", targets: ["IKonaApplication"]),
        .library(name: "IKonaData", targets: ["IKonaData"]),
        .library(name: "IKonaInfrastructure", targets: ["IKonaInfrastructure"]),
        .library(name: "IKonaPresentation", targets: ["IKonaPresentation"]),
        .library(name: "IKonaDataTestSupport", targets: ["IKonaDataTestSupport"]),
        .library(name: "IKonaApplicationTestSupport", targets: ["IKonaApplicationTestSupport"]),
        .library(name: "IKonaPresentationTestSupport", targets: ["IKonaPresentationTestSupport"]),
        // Loaded by /usr/bin/perl, never by iKona's own code; linked by the app only to be embedded.
        .library(name: "IKonaMediaRemoteHelper", type: .dynamic, targets: ["IKonaMediaRemoteHelper"]),
    ],
    targets: [
        // Domain depends on nothing.
        .target(name: "IKonaDomain"),
        // Application depends on Domain only.
        .target(name: "IKonaApplication", dependencies: ["IKonaDomain"]),
        // Adapters implement Domain ports.
        .target(name: "IKonaData", dependencies: ["IKonaDomain"]),
        .target(
            name: "IKonaInfrastructure",
            dependencies: ["IKonaDomain"],
            resources: [.process("Resources")],
            swiftSettings: mainActorByDefault
        ),
        // Objective-C helper that reads MediaRemote from inside an Apple-signed host (see ARCHITECTURE.md).
        .target(
            name: "IKonaMediaRemoteHelper",
            // Xcode instruments package targets for code coverage, but links this Objective-C dylib
            // without the profile runtime. The helper runs inside perl and must not be instrumented.
            cSettings: [.unsafeFlags(["-fno-profile-instr-generate", "-fno-coverage-mapping"])]
        ),
        // Presentation sees use case contracts, never adapters.
        .target(
            name: "IKonaPresentation",
            dependencies: ["IKonaApplication", "IKonaDomain"],
            resources: [.process("Resources")],
            swiftSettings: mainActorByDefault
        ),

        .target(name: "IKonaDataTestSupport", dependencies: ["IKonaData", "IKonaDomain"]),
        .target(name: "IKonaApplicationTestSupport", dependencies: ["IKonaApplication", "IKonaDomain"]),
        .target(name: "IKonaPresentationTestSupport", dependencies: ["IKonaPresentation", "IKonaApplication", "IKonaDomain"]),
        // Test targets are added per module when its first test is written.
        .testTarget(name: "IKonaDomainTests", dependencies: ["IKonaDomain"]),
        .testTarget(name: "IKonaApplicationTests", dependencies: ["IKonaApplication", "IKonaDomain", "IKonaApplicationTestSupport"]),
        .testTarget(name: "IKonaDataTests", dependencies: ["IKonaData", "IKonaDomain", "IKonaDataTestSupport"]),
        .testTarget(name: "IKonaInfrastructureTests", dependencies: ["IKonaInfrastructure", "IKonaDomain"]),
        .testTarget(
            name: "IKonaPresentationTests",
            dependencies: ["IKonaPresentation", "IKonaApplication", "IKonaDomain", "IKonaApplicationTestSupport",
                           "IKonaPresentationTestSupport"]
        ),
    ]
)
