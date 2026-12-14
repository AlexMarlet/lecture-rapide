// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LectureRapide",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "LectureRapide", targets: ["LectureRapide"]),
        .library(name: "LectureRapideCore", targets: ["LectureRapideCore"]),
    ],
    targets: [
        // Logique pure (nettoyage du texte, découpage en mots, rythme) : testable sans interface.
        .target(name: "LectureRapideCore"),
        // L'application macOS (barre de menus, Service clic droit, fenêtre de lecture).
        .executableTarget(
            name: "LectureRapide",
            dependencies: ["LectureRapideCore"]
        ),
        .testTarget(
            name: "LectureRapideCoreTests",
            dependencies: ["LectureRapideCore"],
            exclude: ["Fixtures"]
        ),
    ]
)
