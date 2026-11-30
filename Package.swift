// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MyCat",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "MyCat", targets: ["MyCat"])],
    targets: [.executableTarget(name: "MyCat")]
)
