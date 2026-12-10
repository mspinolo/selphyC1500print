// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "SELPHYCP1500Print",
    // macOS 27.0 for now; 27.2 (owner's target) as soon as the CI runner image runs 27.2, so that
    // the macOS tests keep running (the workflow says when).
    platforms: [.macOS("27.0")],
    products: [
        .executable(name: "SELPHYCP1500Print", targets: ["SELPHYCP1500Print"]),
        // The macOS Share menu entry, packed into the app by scripts/make-app.sh.
        .executable(name: "SELPHYShareExtension", targets: ["SELPHYShareExtension"])
    ],
    targets: [
        // Vendored LittleCMS (see Sources/CLittleCMS/VENDORED.md): identical numerical
        // behaviour on Linux and macOS, no Homebrew dependency.
        .target(
            name: "CLittleCMS",
            path: "Sources/CLittleCMS",
            exclude: ["LICENSE", "VENDORED.md"],
            sources: ["src"],
            publicHeadersPath: "include",
            cSettings: [
                .headerSearchPath("src"),
                .define("HasTHREADS", to: "1"),
                .define("HAVE_GMTIME_R", to: "1")
            ]
        ),
        // Portable colour core (also built and tested on Linux through CMakeLists.txt).
        .target(
            name: "SELPHYColorCore",
            dependencies: ["CLittleCMS"],
            path: "Sources/SELPHYColorCore",
            publicHeadersPath: "include"
        ),
        // Read-only state of the printer queue and of the user's jobs (CUPS, macOS only).
        .target(
            name: "CPrintQueue",
            path: "Sources/CPrintQueue",
            publicHeadersPath: "include",
            linkerSettings: [.linkedLibrary("cups")]
        ),
        // Which files are photos the app reads and how a lent photo is copied: shared by the app
        // and its Share extension.
        .target(
            name: "PhotoImport",
            path: "Sources/PhotoImport"
        ),
        .executableTarget(
            name: "SELPHYCP1500Print",
            dependencies: ["SELPHYColorCore", "CPrintQueue", "PhotoImport"],
            path: "Sources/SELPHYCP1500Print"
        ),
        // The Share extension (an .appex inside the app). Its process starts in NSExtensionMain,
        // as with Xcode's app extension targets.
        .executableTarget(
            name: "SELPHYShareExtension",
            dependencies: ["PhotoImport"],
            path: "Sources/SELPHYShareExtension",
            linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]
        ),
        .testTarget(
            name: "SELPHYCP1500PrintTests",
            dependencies: ["SELPHYCP1500Print", "SELPHYColorCore", "PhotoImport"],
            path: "Tests/SELPHYCP1500PrintTests"
        )
    ],
    // Swift 6 language mode: complete, compile-time data-race checking.
    swiftLanguageModes: [.v6]
)
