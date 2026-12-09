# Calidad y tests

## Cómo se ejecutan

```bash
swift build --package-path FoodMatchCore   # Domain + Data (en macOS)
swift test  --package-path FoodMatchCore   # tests del dominio, sin simulador
xcodebuild -project FoodMatch.xcodeproj -scheme FoodMatch \
  -destination 'generic/platform=iOS Simulator' build   # la app
```

Los tests no necesitan simulador. Los tests usan **Swift Testing** (`@Test`, `#expect`) y repositorios en memoria.

## Qué está cubierto

| Suite | Qué protege |
| --- | --- |
| `RankRecipesUseCaseTests` | Filtro de esfuerzo (también en modo antojo), recetas corruptas, coincidencia mínima del 75 %, `NOW` frente a `TOMORROW`, urgencia, variedad, ventana de historial y normalización del score |
| `RankingEdgeCaseTests` | Ids repetidos en el catálogo (sin crash, gana el primero), ids huérfanos, ingredientes repetidos dentro de una receta, despensa y catálogo vacíos, historial con fecha futura, entrada más reciente del historial y desempates deterministas |
| `ScoringStrategyTests` | Cada estrategia por separado, pesos que suman 1 y modo antojo sin señales de despensa |
| `EntityTests` | Límites del nivel de esfuerzo y registro del historial |

## Garantías

- **Deterministas:** el caso de uso recibe el reloj por parámetro y los tests usan una fecha fija.
- **Frontera del dominio:** el CI ejecuta los tests también en Linux, donde SwiftData no existe. Si el dominio llegara a importarlo, ese job falla.
- **CI en cada PR:** GitHub Actions compila Domain y Data en macOS, ejecuta los tests en macOS y Linux y compila la app iOS con `xcodebuild`.

## Qué falta

- Tests de integración de los repositorios SwiftData con un `ModelContainer` en memoria (necesitan macOS).
- Tests de la capa de presentación cuando exista (Fase 2).
