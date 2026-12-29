// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ArcReplica",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "ArcReplicaCore", targets: ["ArcReplicaCore"]),
        .library(name: "ArcReplicaDesign", targets: ["ArcReplicaDesign"]),
        .library(name: "ArcReplicaKit", targets: ["ArcReplicaKit"]),
        .executable(name: "ArcReplica", targets: ["ArcReplica"]),
        .executable(name: "ArcAssetTool", targets: ["ArcAssetTool"]),
        .executable(name: "ArcDesignChecks", targets: ["ArcDesignChecks"]),
        .executable(name: "ArcPerformanceTool", targets: ["ArcPerformanceTool"]),
        .executable(name: "ArcCoreChecks", targets: ["ArcCoreChecks"]),
        .executable(name: "ArcConfigTool", targets: ["ArcConfigTool"]),
    ],
    targets: [
        .target(name: "ArcCrashLog", linkerSettings: [.linkedFramework("Foundation")]),
        .target(name: "ArcReplicaCore", dependencies: ["ArcCrashLog"]),
        .target(name: "ArcReplicaDesign", resources: [.copy("Resources")]),
        .target(name: "ArcNativeBridge", linkerSettings: [
            .linkedFramework("Cocoa"), .linkedFramework("WebKit"),
        ]),
        .target(
            name: "ArcReplicaKit", dependencies: ["ArcReplicaCore", "ArcReplicaDesign", "ArcNativeBridge"]),
        .executableTarget(name: "ArcReplica", dependencies: ["ArcReplicaKit"]),
        .executableTarget(name: "ArcAssetTool", dependencies: ["ArcReplicaDesign"]),
        .executableTarget(name: "ArcPerformanceTool", dependencies: ["ArcReplicaCore"]),
        .executableTarget(name: "ArcConfigTool", dependencies: ["ArcReplicaCore"]),
        .executableTarget(
            name: "ArcCoreChecks", dependencies: ["ArcReplicaCore", "ArcCheckSupport"],
            path: "Tests/ArcReplicaCoreTests"),
        .target(name: "ArcCheckSupport", path: "Tests/Support"),
        .executableTarget(
            name: "ArcDesignChecks", dependencies: ["ArcReplicaDesign", "ArcCheckSupport"],
            path: "Tests/ArcReplicaDesignChecks"),
    ],
    swiftLanguageModes: [.v5]
)
