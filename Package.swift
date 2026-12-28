// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AnimCursor",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.8.0"),
    ],
    targets: [
        // Movement, moods and the sprite format. No drawing and no system events.
        .target(name: "AnimCursorCore"),
        // The built-in characters, drawn with Metal.
        .target(name: "AnimCursorToys", dependencies: ["AnimCursorCore"]),
        .executableTarget(
            name: "AnimCursor",
            dependencies: ["AnimCursorCore", "AnimCursorToys", .product(name: "Sparkle", package: "Sparkle")],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .executableTarget(name: "animcursor-art", dependencies: ["AnimCursorCore", "AnimCursorToys"]),
        .testTarget(name: "AnimCursorCoreTests", dependencies: ["AnimCursorCore"]),
        .testTarget(name: "AnimCursorToysTests", dependencies: ["AnimCursorCore", "AnimCursorToys"]),
    ]
)
