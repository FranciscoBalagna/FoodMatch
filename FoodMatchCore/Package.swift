// swift-tools-version: 6.0
import PackageDescription

// Domain: Swift puro + Foundation, sin dependencias. No puede ver Data ni la app.
var products: [Product] = [
    .library(name: "FoodMatchDomain", targets: ["FoodMatchDomain"])
]
var targets: [Target] = [
    .target(name: "FoodMatchDomain"),
    .testTarget(name: "FoodMatchDomainTests", dependencies: ["FoodMatchDomain"])
]

// Data depende de SwiftData, que solo existe en plataformas Apple. En Linux el paquete se queda
// solo con Domain: el job de Linux del CI demuestra así que el dominio no depende de SwiftData.
#if !os(Linux)
products.append(.library(name: "FoodMatchData", targets: ["FoodMatchData"]))
targets.append(.target(name: "FoodMatchData", dependencies: ["FoodMatchDomain"]))
#endif

let package = Package(
    name: "FoodMatchCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: products,
    targets: targets
)
