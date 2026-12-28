// swift-tools-version: 5.9
import PackageDescription

// Die Logik der App ohne Firebase und ohne Oberfläche. Läuft auch auf dem Mac,
// damit `swift test` sie ohne Simulator prüfen kann.
let package = Package(
    name: "FamilyCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "FamilyCore", targets: ["FamilyCore"])],
    targets: [
        .target(name: "FamilyCore"),
        .testTarget(name: "FamilyCoreTests", dependencies: ["FamilyCore"]),
    ]
)
