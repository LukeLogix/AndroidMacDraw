// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AndroidMacDraw",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "AndroidMacDraw",
            path: "AndroidMacDraw",
            resources: [
                .process("Canvas/Shaders.metal")
            ]
        )
    ]
)
