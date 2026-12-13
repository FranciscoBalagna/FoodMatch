// swift-tools-version: 6.0
import PackageDescription

// Domain: Swift puro + Foundation, sin dependencias. No puede ver Data ni la app.
// Presentation: ViewModels con Observation. Solo ve Domain, nunca Data ni SwiftData (ADR 0008).
var products: [Product] = [
    .library(name: "FoodMatchDomain", targets: ["FoodMatchDomain"]),
    .library(name: "FoodMatchPresentation", targets: ["FoodMatchPresentation"])
]
var targets: [Target] = [
    .target(name: "FoodMatchDomain"),
    .target(name: "FoodMatchPresentation", dependencies: ["FoodMatchDomain"]),
    // In-memory repositories and fixtures shared by every test target. Not a product: the app never sees it.
    .target(name: "FoodMatchTestSupport", dependencies: ["FoodMatchDomain"]),
    .testTarget(name: "FoodMatchDomainTests", dependencies: ["FoodMatchDomain", "FoodMatchTestSupport"]),
    .testTarget(
        name: "FoodMatchPresentationTests",
        dependencies: ["FoodMatchPresentation", "FoodMatchDomain", "FoodMatchTestSupport"]
    )
]

// Data depende de SwiftData, que solo existe en plataformas Apple. En Linux el paquete se queda
// solo con Domain: el job de Linux del CI demuestra así que el dominio no depende de SwiftData.
#if !os(Linux)
products.append(.library(name: "FoodMatchData", targets: ["FoodMatchData"]))
targets.append(.target(name: "FoodMatchData", dependencies: ["FoodMatchDomain"]))
// Tests de integración de los repositorios SwiftData con un contenedor en memoria. Solo macOS.
targets.append(.testTarget(name: "FoodMatchDataTests", dependencies: ["FoodMatchData", "FoodMatchDomain"]))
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
