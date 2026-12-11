# 🍽️ FoodMatch

> Decide qué cocinar hoy con lo que ya tienes en la nevera y el congelador, priorizando lo que está a punto de caducar.

![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-iOS%2017%2B-000000?logo=apple&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-Clean%20Architecture-blue)
![Status](https://img.shields.io/badge/Status-En%20desarrollo-yellow)
![License](https://img.shields.io/badge/Licencia-MIT-lightgrey)

## Índice

- [Descripción](#descripción)
- [Cómo funciona](#cómo-funciona)
- [Arquitectura](#arquitectura)
- [Stack tecnológico](#stack-tecnológico)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Roadmap](#roadmap)
- [El motor de ranking](#el-motor-de-ranking)
- [Cómo ejecutar el proyecto](#cómo-ejecutar-el-proyecto)
- [Testing](#testing)
- [Documentación](#documentación)
- [Licencia](#licencia)
- [Autor](#autor)

## Descripción

FoodMatch es una app iOS que resuelve la pregunta de todos los días: **¿qué como hoy?** En vez de decidir a ciegas, cruza tu despensa (nevera + congelador) con un catálogo de recetas y propone, en orden, las que:

- Ya se pueden preparar con lo que hay en casa.
- Usan ingredientes frescos a punto de caducar, para reducir el desperdicio.
- Encajan con la energía disponible ese día (nada de recetas elaboradas si solo se quiere ensamblar algo en 5 minutos).
- No se han cocinado hace poco, para no repetir siempre lo mismo.

## Cómo funciona

El corazón de la app es un motor de ranking que combina varias señales de negocio en un único score por receta:

```mermaid
flowchart TD
    inputs[Entradas de datos]
    filters[Disponibilidad y filtros duros]
    scoring[Scoring ponderado]
    output[Ranking final ordenado]
    inputs --> filters --> scoring --> output
```

Las entradas son la despensa actual, los filtros del usuario, el catálogo de recetas e ingredientes y el historial de comidas. La salida es una lista ordenada de recetas, cada una con su score, su porcentaje de coincidencia y los ingredientes que faltan.

## Arquitectura

Clean Architecture con inversión de dependencias estricta: el dominio no sabe que SwiftData existe. Cada capa es un **módulo Swift** distinto, así que las fronteras las vigila el compilador y no solo la disciplina.

```mermaid
flowchart LR
    subgraph app["App (FoodMatch)"]
        root[Composition root]
    end
    subgraph core["Paquete FoodMatchCore"]
        subgraph domain["FoodMatchDomain"]
            entities[Entidades]
            protocols[Protocolos de repositorio]
            usecases[Casos de uso y scoring]
        end
        subgraph data["FoodMatchData"]
            persistence[Modelos SwiftData]
            repos[Repositorios]
        end
    end
    root --> usecases
    root --> repos
    repos -->|implementa| protocols
    persistence -->|mapea| entities
```

- **FoodMatchDomain**: entidades puras (`struct`), protocolos de repositorio, casos de uso y estrategias de scoring. Solo depende de `Foundation`. Se compila y se prueba también en Linux, lo que demuestra que no depende de SwiftData.
- **FoodMatchData**: modelos `@Model` de SwiftData (sufijo `Entity`) y repositorios `@ModelActor`. Todo es interno al módulo salvo `FoodMatchPersistence` (crea el `ModelContainer`) y `SwiftDataRepositories` (expone los repositorios como protocolos de dominio).
- **App**: composition root (`AppDependencies`), donde se conectan las implementaciones concretas con los casos de uso. A partir de la Fase 2, también la capa de presentación.

| Principio SOLID | Dónde se aplica |
|---|---|
| Single Responsibility | Cada `RecipeScoringStrategy` calcula una única señal de negocio |
| Open/Closed | Una señal de ranking nueva es un archivo nuevo, sin tocar el caso de uso |
| Liskov Substitution | Todas las estrategias son intercambiables a través del mismo protocolo |
| Interface Segregation | Repositorios pequeños, uno por agregado (Ingredient, Recipe, Pantry, MealHistory) |
| Dependency Inversion | `RankRecipesUseCase` depende de protocolos, nunca de SwiftData |

Las decisiones de arquitectura están razonadas en [docs/04-decisiones](docs/04-decisiones/README.md).

## Stack tecnológico

- **Lenguaje**: Swift 6 (modo estricto de concurrencia)
- **UI**: SwiftUI (a partir de la Fase 2)
- **Persistencia**: SwiftData
- **Concurrencia**: async/await + actors (`@ModelActor`)
- **Tests**: Swift Testing
- **CI**: GitHub Actions (macOS y Linux)
- **Target**: iOS 17+
- **Patrón de diseño principal**: Strategy para el motor de ranking

## Estructura del proyecto

```
FoodMatch/
├── FoodMatch/                      # Target de la app (composition root)
│   ├── FoodMatchApp.swift
│   └── AppDependencies.swift
├── FoodMatchCore/                  # Paquete Swift local
│   ├── Package.swift
│   ├── Sources/
│   │   ├── FoodMatchDomain/
│   │   │   ├── Entities/
│   │   │   ├── Repositories/
│   │   │   └── UseCases/
│   │   │       └── Scoring/
│   │   └── FoodMatchData/
│   │       ├── FoodMatchPersistence.swift
│   │       ├── Persistence/
│   │       └── Repositories/
│   └── Tests/
│       └── FoodMatchDomainTests/
├── docs/                           # Misión, producto, arquitectura y decisiones (ADR)
└── .github/workflows/ci.yml
```

El detalle de cada carpeta está en [docs/03-tecnico/ESTRUCTURA.md](docs/03-tecnico/ESTRUCTURA.md).

## Roadmap

- [x] **Fase 1 · Modelos de datos y motor de ranking**
  Entidades de dominio, persistencia SwiftData, repositorios y el algoritmo de scoring ponderado.
- [x] **Fase 1.5 · Base del proyecto**
  Paquete Swift con Domain y Data como módulos separados, tests del motor de ranking con repositorios en memoria y reloj inyectado, CI y documentación.
- [ ] **Fase 2 · Capa de presentación**
  ViewModels + vistas SwiftUI. Interacción tipo swipe sobre `RecipeRankingResult` y pantalla de gestión de despensa (añadir con caducidad estimada, corregir la fecha y mover entre nevera y congelador).
- [ ] **Fase 3 · Enriquecimiento de recetas**
  Parsing del campo `url` (Reels de Instagram, TikTok) para autocompletar `ingredientIds` al guardar una receta nueva.
- [ ] **Fase 4 · Notificaciones y alertas**
  Notificaciones locales cuando un ingrediente perecedero lleva varios días en la nevera sin usarse.
- [ ] **Fase 5 · Sincronización**
  Sync entre dispositivos vía CloudKit, que SwiftData soporta de forma casi nativa.

## El motor de ranking

### Modelos de dominio

| Modelo | Responsabilidad |
|---|---|
| `Ingredient` | Un ingrediente del catálogo: categoría, si es perecedero (`ExpirationType`), si admite congelarse y su vida típica en nevera (`defaultShelfLifeDays`) |
| `Recipe` | Una receta: ingredientes requeridos, nivel de esfuerzo (`lazinessLevel` de 1 a 5) y si el plato final se puede congelar |
| `PantryItem` | Una unidad de un ingrediente en casa: dónde está (`StorageLocation`: nevera o congelador), cuándo se añadió y, opcionalmente, cuándo caduca |
| `PantryState` | Estado actual de la despensa: la lista de `PantryItem` |
| `UserFilters` | Preferencias de la sesión: esfuerzo máximo, `timingPreference` (NOW/TOMORROW) y `cravingMode` |
| `MealHistoryEntry` | Registro de cuándo se cocinó cada receta, usado para el cálculo de variedad |

### Estrategias de scoring

Cuatro estrategias (Strategy Pattern), cada una devuelve un valor entre 0 y 1, combinadas por peso:

| Estrategia | Peso | Qué mide |
|---|---|---|
| `AvailabilityScorer` | 40% | Porcentaje de ingredientes de la receta ya disponibles |
| `UrgencyScorer` | 30% | Cuánto rescata la receta ingredientes de la nevera a punto de caducar |
| `VarietyScorer` | 20% | Cuánto hace que no se cocina esa receta (cooldown de 10 días) |
| `FreezerFlexibilityScorer` | 10% | Si el plato final se puede congelar, para flexibilidad de meal-prep |

### Reglas de negocio clave

- Con `timingPreference = NOW`, solo cuenta lo que ya está en la nevera. Con `TOMORROW`, también lo congelado, porque hay tiempo de descongelar.
- La urgencia solo se calcula sobre ingredientes de nevera: uno ya congelado está a salvo.
- Con fecha de caducidad, la urgencia es máxima si caduca hoy o mañana y baja de forma lineal hasta cero a los 7 días. Sin fecha, se estima por el tipo de ingrediente (perecedero o duradero).
- Lo caducado no cuenta como disponible. Lo que caduca hoy, sí.
- Introducir la fecha no es obligatorio: al añadir algo a la nevera sin fecha, se estima con la vida típica del ingrediente y se puede corregir después.
- Con `cravingMode = true` se apagan Disponibilidad y Urgencia, por ser señales de despensa, y el ranking se apoya en variedad y flexibilidad de congelación. El filtro de `lazinessLevel` sigue aplicando siempre: el antojo no cambia la energía disponible ese día.
- No se oculta ninguna receta por lo que falte: la disponibilidad pesa en el score y cada receta dice qué le falta ([ADR 0011](docs/04-decisiones/0011-mostrar-todas-las-recetas.md)).

Todas estas reglas están cubiertas por tests en [`RankRecipesUseCaseTests`](FoodMatchCore/Tests/FoodMatchDomainTests/RankRecipesUseCaseTests.swift) y [`PantryTests`](FoodMatchCore/Tests/FoodMatchDomainTests/PantryTests.swift).

## Cómo ejecutar el proyecto

**Requisitos:**

- Xcode con soporte de Swift 6
- iOS 17+ como deployment target (por SwiftData y `@ModelActor`)

**Pasos:**

1. Clonar el repositorio.
2. Abrir `FoodMatch.xcodeproj` en Xcode.
3. Seleccionar un simulador de iOS 17+.
4. Ejecutar con `Cmd + R`.

> La app tiene dos pestañas: **Hoy** (de momento, una lista con el ranking) y **Despensa** (añadir alimentos con caducidad estimada, verlos por urgencia, congelar, descongelar y quitar). La primera vez que se abre, la app carga un catálogo de 50 ingredientes comunes ([CATALOGO-INICIAL.md](docs/02-producto/CATALOGO-INICIAL.md)); lo que falte se crea desde la búsqueda de «Añadir».

## Testing

El diseño con inyección de dependencias (protocolos de repositorio, `RecipeScoringStrategyProvider` inyectable y reloj inyectado) permite probar `RankRecipesUseCase` con repositorios en memoria, sin arrancar SwiftData ni la UI.

```bash
swift test --package-path FoodMatchCore
```

Los tests no necesitan simulador y se ejecutan en macOS y en Linux. Más detalle en [docs/03-tecnico/CALIDAD.md](docs/03-tecnico/CALIDAD.md).

## Documentación

Toda la documentación vive en [`docs/`](docs/README.md), junto al código, y se actualiza en el mismo pull request que el cambio que describe.

## Licencia

[MIT](LICENSE)

## Autor

**Francisco Balagna** · [github.com/FranciscoBalagna](https://github.com/FranciscoBalagna)
