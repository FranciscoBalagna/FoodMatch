# Estructura del repositorio

```
FoodMatch/
├── FoodMatch.xcodeproj             # Proyecto de la app
├── FoodMatch/                      # Target de la app
│   ├── FoodMatchApp.swift          # @main, crea el ModelContainer
│   └── AppDependencies.swift       # Composition root
├── FoodMatchCore/                  # Paquete Swift local
│   ├── Package.swift
│   ├── Sources/
│   │   ├── FoodMatchDomain/
│   │   │   ├── Entities/           # Ingredient, Recipe, PantryItem, PantryState, UserFilters…
│   │   │   ├── Repositories/       # Protocolos, uno por agregado
│   │   │   └── UseCases/           # RankRecipes, RecordMealSelection y Pantry/ (casos de uso de la despensa)
│   │   │       └── Scoring/        # Una estrategia por fichero + provider
│   │   └── FoodMatchData/
│   │       ├── FoodMatchPersistence.swift   # API pública de la capa
│   │       ├── Persistence/        # Modelos @Model (sufijo Entity)
│   │       └── Repositories/       # Implementaciones @ModelActor
│   └── Tests/
│       └── FoodMatchDomainTests/
│           ├── Support/            # Repositorios en memoria y fixtures
│           └── *Tests.swift
├── docs/
└── .github/workflows/ci.yml
```

## Dónde añadir cada cosa

| Quiero… | Dónde |
| --- | --- |
| Una señal nueva de ranking | Fichero nuevo en `Scoring/` conforme a `RecipeScoringStrategy` y añadirla al provider |
| Un caso de uso | `FoodMatchDomain/UseCases/` + sus tests |
| Un campo persistido | Entidad de dominio + `…Entity` + `toDomain()` / `fromDomain()` (y ADR si cambia el esquema) |
| Una pantalla (Fase 2) | Target de la app, nunca en el paquete de dominio |
