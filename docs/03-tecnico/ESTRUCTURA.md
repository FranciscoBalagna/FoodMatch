# Estructura del repositorio

```
FoodMatch/
├── FoodMatch.xcodeproj             # Proyecto de la app
├── FoodMatch/                      # Target de la app
│   ├── FoodMatchApp.swift          # @main, crea el ModelContainer y AppDependencies
│   ├── AppDependencies.swift       # Composition root: repositorios, reloj, calendario y fábricas de ViewModels
│   ├── RootView.swift              # TabView Hoy / Despensa
│   └── Features/                   # Vistas SwiftUI por pantalla: Today/ y Pantry/ (lista, añadir, detalle, descongelar)
├── FoodMatchCore/                  # Paquete Swift local
│   ├── Package.swift
│   ├── Sources/
│   │   ├── FoodMatchDomain/
│   │   │   ├── Entities/           # Ingredient, Recipe, PantryItem, PantryState, UserFilters…
│   │   │   ├── Repositories/       # Protocolos, uno por agregado
│   │   │   └── UseCases/           # RankRecipes, RecordMealSelection, Pantry/ y Catalog/
│   │   │       └── Scoring/        # Una estrategia por fichero + provider
│   │   ├── FoodMatchData/
│   │   │   ├── FoodMatchPersistence.swift   # API pública de la capa
│   │   │   ├── Persistence/        # Modelos @Model (sufijo Entity)
│   │   │   └── Repositories/       # Implementaciones @ModelActor
│   │   ├── FoodMatchPresentation/  # ViewModels @Observable, estados y rutas. Solo ve Domain
│   │   └── FoodMatchTestSupport/   # Repositorios en memoria y fixtures, solo para tests
│   └── Tests/
│       ├── FoodMatchDomainTests/
│       └── FoodMatchPresentationTests/
├── docs/
└── .github/workflows/ci.yml
```

## Dónde añadir cada cosa

| Quiero… | Dónde |
| --- | --- |
| Una señal nueva de ranking | Fichero nuevo en `Scoring/` conforme a `RecipeScoringStrategy` y añadirla al provider |
| Un caso de uso | `FoodMatchDomain/UseCases/` + sus tests |
| Un campo persistido | Entidad de dominio + `…Entity` + `toDomain()` / `fromDomain()` (y ADR si cambia el esquema) |
| Una pantalla (Fase 2) | ViewModel en `FoodMatchPresentation` + sus tests, vista en `FoodMatch/Features/` y su fábrica en `AppDependencies` |
| Un repositorio en memoria o un fixture para tests | `FoodMatchTestSupport` |
