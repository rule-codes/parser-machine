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
        ),
        .library(
            name: "Parser Machine Program",
            targets: ["Parser Machine Program"]
        ),
        .library(
            name: "Parser Machine Runtime",
            targets: ["Parser Machine Runtime"]
        ),
        .library(
            name: "Parser Machine Memoization",
            targets: ["Parser Machine Memoization"]
        ),
        .library(
            name: "Parser Machine Compile",
            targets: ["Parser Machine Compile"]
        ),
        .library(
            name: "Parser Machine Combinator",
            targets: ["Parser Machine Combinator"]
        ),
        .library(
            name: "Parser Machine Parse",
            targets: ["Parser Machine Parse"]
        ),
        .library(
            name: "Parser Machine Test Support",
            targets: ["Parser Machine Test Support"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(url: "https://github.com/rule-codes/span", branch: "main", traits: ["Iterator"]),
        .package(url: "https://github.com/rule-codes/ratio", branch: "main", traits: ["Bit", "Ordinal", "Difference"]),
        .package(url: "https://github.com/rule-codes/graph", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/parser",
            branch: "main",
            traits: ["CollectionLeaves", "Collection", "Either"]
        ),
        .package(
            url: "https://github.com/rule-codes/stack",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/tagged",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/machine",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/checkpoint",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/cursor",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/iterator",
            branch: "main"
        ),
    ],
    targets: [

        .target(
            name: "Parser Machine Program",
            dependencies: [
                .product(name: "Parser", package: "parser"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Machine", package: "machine"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Iterator", package: "iterator"),
            ]
        ),

        .target(
            name: "Parser Machine Runtime",
            dependencies: [
                .product(name: "Graph", package: "graph"),
                .target(name: "Parser Machine Program"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Machine", package: "machine"),
                .product(name: "Stack", package: "stack"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Iterator", package: "iterator"),
            ]
        ),

        .target(
            name: "Parser Machine Memoization",
            dependencies: [
                .target(name: "Parser Machine Program"),
                .target(name: "Parser Machine Runtime"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Iterator", package: "iterator"),
            ]
        ),

        .target(
            name: "Parser Machine Compile",
            dependencies: [
                .target(name: "Parser Machine Program"),
                .target(name: "Parser Machine Runtime"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Iterator", package: "iterator"),
            ]
        ),

        .target(
            name: "Parser Machine Combinator",
            dependencies: [
                .target(name: "Parser Machine Program"),
                .target(name: "Parser Machine Runtime"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Iterator", package: "iterator"),
            ]
        ),

        .target(
            name: "Parser Machine Parse",
            dependencies: [
                .target(name: "Parser Machine Runtime"),
                .target(name: "Parser Machine Memoization"),
                .target(name: "Parser Machine Compile"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Cursor", package: "cursor"),
                .product(name: "Iterator", package: "iterator"),
            ]
        ),

        .target(
            name: "Parser Machine",
            dependencies: [
                .target(name: "Parser Machine Program"),
                .target(name: "Parser Machine Runtime"),
                .target(name: "Parser Machine Memoization"),
                .target(name: "Parser Machine Compile"),
                .target(name: "Parser Machine Combinator"),
                .target(name: "Parser Machine Parse"),
            ]
        ),

        .testTarget(
            name: "Parser Machine Program Tests",
            dependencies: [
                .target(name: "Parser Machine Program"),
                .product(name: "Collection Parser Test Support", package: "parser"),
            ]
        ),

        .testTarget(
            name: "Parser Machine Memoization Tests",
            dependencies: [
                .target(name: "Parser Machine Memoization"),
                .product(
                    name: "Tagged Test Support",
                    package: "tagged"
                ),
                .product(name: "Collection Parser Test Support", package: "parser"),
            ]
        ),

        .testTarget(
            name: "Parser Machine Compile Tests",
            dependencies: [
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Index", package: "index"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Iterator", package: "iterator"),
                .product(name: "Cursor", package: "cursor"),
                .target(name: "Parser Machine Compile"),
                .target(name: "Parser Machine Combinator"),
                .product(
                    name: "Cursor Parser Test Support",
                    package: "parser"
                ),
                .product(name: "Collection Parser Test Support", package: "parser"),
                .product(name: "Parser Test Support", package: "parser"),
            ]
        ),

        .testTarget(
            name: "Parser Machine Combinator Tests",
            dependencies: [
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Index", package: "index"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Iterator", package: "iterator"),
                .product(name: "Cursor", package: "cursor"),
                .target(name: "Parser Machine Combinator"),
                .target(name: "Parser Machine Parse"),
                .product(
                    name: "Cursor Parser Test Support",
                    package: "parser"
                ),
                .product(name: "Collection Parser Test Support", package: "parser"),
                .product(name: "Parser Test Support", package: "parser"),
            ]
        ),

        .testTarget(
            name: "Parser Machine Parse Tests",
            dependencies: [
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Index", package: "index"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Iterator", package: "iterator"),
                .product(name: "Cursor", package: "cursor"),
                .target(name: "Parser Machine Parse"),
                .target(name: "Parser Machine Combinator"),

                .target(name: "Parser Machine Memoization"),
                .product(
                    name: "Cursor Parser Test Support",
                    package: "parser"
                ),
                .product(name: "Collection Parser Test Support", package: "parser"),
                .product(name: "Parser Test Support", package: "parser"),
            ]
        ),

        .testTarget(
            name: "Parser Machine Equivalence Tests",
            dependencies: [
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Index", package: "index"),
                .product(name: "Checkpoint", package: "checkpoint"),
                .product(name: "Iterator", package: "iterator"),
                .product(name: "Cursor", package: "cursor"),
                .target(name: "Parser Machine Compile"),
                .target(name: "Parser Machine Combinator"),
                .product(
                    name: "Cursor Parser Test Support",
                    package: "parser"
                ),
                .product(name: "Collection Parser Test Support", package: "parser"),
                .product(name: "Parser Test Support", package: "parser"),
            ]
        ),

        .target(
            name: "Parser Machine Test Support",
            dependencies: [
                .target(name: "Parser Machine"),
                .product(
                    name: "Cursor Parser Test Support",
                    package: "parser"
                ),
                .product(
                    name: "Tagged Test Support",
                    package: "tagged"
                ),
            ],
            path: "Tests/Support"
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
