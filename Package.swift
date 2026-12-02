// swift-tools-version: 6.0
import PackageDescription

// Pure rotation logic, tested with Swift Testing on macOS CI. The app target compiles the
// same Sources/Domain files directly (see scripts/generate_project.py).
let package = Package(
    name: "SlangenwisselDomain",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "SlangenwisselDomain", targets: ["SlangenwisselDomain"])],
    targets: [
        .target(name: "SlangenwisselDomain", path: "Sources/Domain"),
        .testTarget(name: "SlangenwisselDomainTests", dependencies: ["SlangenwisselDomain"], path: "Tests/Domain",
                    resources: [.copy("Fixtures/official-patterns.json")])
    ]
)
