// swift-tools-version: 5.9
import PackageDescription

let modules = ["WindowModule", "CaptureModule", "OCRModule", "FinderModule", "ClipboardModule", "NormalizeModule", "OrganizeModule", "KeyboardModule", "UninstallerCore", "UninstallerModule"]

let package = Package(
    name: "PolyMac",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "PolyMacCore", targets: ["PolyMacCore"]),
        .executable(name: "PolyMac", targets: ["PolyMacApp"]),
    ] + modules.map { .library(name: $0, targets: [$0]) },
    targets: [
        .target(name: "PolyMacL10n"),
        // 자동 업데이트 (MIT, 기본 꺼짐 — docs/SECURITY.md). scripts/fetch-sparkle.sh가 체크섬을 확인해 받아 둔다
        .binaryTarget(name: "Sparkle", path: "Vendor/Sparkle/Sparkle.xcframework"),
        .target(name: "PolyMacCore", dependencies: ["PolyMacL10n"]),
        .target(name: "UninstallerCore", dependencies: ["PolyMacL10n"]),
        .testTarget(name: "PolyMacL10nTests", dependencies: ["PolyMacL10n"]),
        .testTarget(name: "PolyMacCoreTests", dependencies: ["PolyMacCore"]),
        .testTarget(name: "NormalizeModuleTests", dependencies: ["NormalizeModule"]),
        .testTarget(name: "OrganizeModuleTests", dependencies: ["OrganizeModule"]),
        .testTarget(name: "ClipboardModuleTests", dependencies: ["ClipboardModule"]),
        .testTarget(name: "OCRModuleTests", dependencies: ["OCRModule"]),
        .testTarget(name: "WindowModuleTests", dependencies: ["WindowModule"]),
        .testTarget(name: "KeyboardModuleTests", dependencies: ["KeyboardModule"]),
        .testTarget(name: "FinderModuleTests", dependencies: ["FinderModule"]),
        .testTarget(name: "CaptureModuleTests", dependencies: ["CaptureModule"]),
        .testTarget(name: "UninstallerCoreTests", dependencies: ["UninstallerCore", "PolyMacL10n"]),
        .testTarget(name: "UninstallerModuleTests", dependencies: ["UninstallerModule", "UninstallerCore"]),
        .testTarget(name: "PolyMacAppTests", dependencies: ["PolyMacApp", "PolyMacCore"]),
        .target(name: "CaptureModule", dependencies: ["PolyMacCore", "OCRModule"]),
        .target(name: "UninstallerModule", dependencies: ["PolyMacCore", "UninstallerCore"]),
        // 개발용 OCR 정확도 측정 (scripts/ocr-bench.sh) — 앱 번들에는 들어가지 않는다
        .executableTarget(name: "OCRBench", dependencies: ["OCRModule"]),
        .executableTarget(name: "PolyMacApp", dependencies: ["PolyMacCore", "Sparkle"] + modules.map { .target(name: $0) }),
    ] + modules.filter { !["CaptureModule", "UninstallerModule", "UninstallerCore"].contains($0) }.map { .target(name: $0, dependencies: ["PolyMacCore"]) }
)
