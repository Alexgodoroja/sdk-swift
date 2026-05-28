// swift-tools-version: 5.9
// Minimal stand-alone SwiftPM project that mirrors the README's "Quick start" block
// and is exercised by sdk-examples-smoke-test CI on every PR.
import PackageDescription

let package = Package(
    name: "Quickstart",
    platforms: [.macOS(.v12)],
    dependencies: [
        .package(name: "sdk-swift", path: "../.."),
    ],
    targets: [
        .executableTarget(
            name: "Quickstart",
            dependencies: [
                .product(name: "Pilot", package: "sdk-swift"),
            ],
            path: ".",
            sources: ["main.swift"]
        ),
    ]
)
