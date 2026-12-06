// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "parser-machine",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "Parser Machine",
            targets: ["Parser Machine"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/graph", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/parser",
            branch: "main",
            traits: ["CollectionLeaves", "Collection", "Either"]
        ),
        .package(url: "https://github.com/rule-codes/stack", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/machine", branch: "main"),
        .package(url: "https://github.com/rule-codes/checkpoint", branch: "main"),
        .package(url: "https://github.com/rule-codes/cursor", branch: "main"),
        .package(url: "https://github.com/rule-codes/iterator", branch: "main"),
    ],
    targets: [
        .target(
            name: "Parser Machine",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Graph", package: "graph"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Stack", package: "stack"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Machine", package: "machine"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Iterator", package: "iterator"),
            ]
        ),
        .testTarget(
            name: "Parser Machine Tests",
            dependencies: [
                .target(name: "Parser Machine"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Iterator", package: "iterator"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Machine", package: "machine"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
