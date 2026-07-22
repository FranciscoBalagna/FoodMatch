{\rtf1\ansi\ansicpg1252\cocoartf2870
\cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fswiss\fcharset0 Helvetica;}
{\colortbl;\red255\green255\blue255;}
{\*\expandedcolortbl;;}
\paperw11900\paperh16840\margl1440\margr1440\vieww11520\viewh8400\viewkind0
\pard\tx720\tx1440\tx2160\tx2880\tx3600\tx4320\tx5040\tx5760\tx6480\tx7200\tx7920\tx8640\pardirnatural\partightenfactor0

\f0\fs24 \cf0 # \uc0\u55356 \u57213 \u65039  FoodMatch\
\
> Decide qu\'e9 cocinar hoy con lo que ya tienes en la nevera y el congelador \'97 priorizando lo que est\'e1 a punto de caducar.\
\
![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white)\
![Platform](https://img.shields.io/badge/Platform-iOS%2017%2B-000000?logo=apple&logoColor=white)\
![Architecture](https://img.shields.io/badge/Architecture-Clean%20Architecture-blue)\
![Status](https://img.shields.io/badge/Status-En%20desarrollo-yellow)\
![License](https://img.shields.io/badge/Licencia-MIT-lightgrey)\
\
## \'cdndice\
\
- [Descripci\'f3n](#descripci\'f3n)\
- [C\'f3mo funciona](#c\'f3mo-funciona)\
- [Arquitectura](#arquitectura)\
- [Stack tecnol\'f3gico](#stack-tecnol\'f3gico)\
- [Estructura del proyecto](#estructura-del-proyecto)\
- [Roadmap](#roadmap)\
- [Fase 1 en detalle](#fase-1-en-detalle)\
- [C\'f3mo ejecutar el proyecto](#c\'f3mo-ejecutar-el-proyecto)\
- [Testing](#testing)\
- [Contribuciones](#contribuciones)\
- [Licencia](#licencia)\
- [Autor](#autor)\
\
## Descripci\'f3n\
\
FoodMatch es una app iOS que resuelve la pregunta de todos los d\'edas: **\'bfqu\'e9 como hoy?** En vez de decidir a ciegas, cruza tu despensa (nevera + congelador) con un cat\'e1logo de recetas y propone, en orden, las que:\
\
- Ya se pueden preparar con lo que hay en casa.\
- Usan ingredientes frescos a punto de caducar, para reducir el desperdicio.\
- Encajan con la energ\'eda disponible ese d\'eda (nada de recetas elaboradas si solo se quiere ensamblar algo en 5 minutos).\
- No se han cocinado hace poco, para no repetir siempre lo mismo.\
\
## C\'f3mo funciona\
\
El coraz\'f3n de la app es un motor de ranking din\'e1mico que combina varias se\'f1ales de negocio en un \'fanico score por receta:\
\
```mermaid\
flowchart TD\
    inputs[Entradas de datos]\
    filters[Disponibilidad y filtros duros]\
    scoring[Scoring ponderado]\
    output[Ranking final ordenado]\
    inputs --> filters --> scoring --> output\
```\
\
Las entradas son la despensa actual, los filtros del usuario, el cat\'e1logo de recetas/ingredientes y el historial de comidas. La salida es una lista ordenada de recetas, cada una con su score, su porcentaje de coincidencia y los ingredientes que faltan.\
\
## Arquitectura\
\
Clean Architecture con inversi\'f3n de dependencias estricta: el dominio no sabe que SwiftData existe.\
\
```mermaid\
flowchart LR\
    subgraph domain["Domain"]\
        entities[Entidades]\
        protocols[Protocolos de repositorio]\
        usecases[Casos de uso y scoring]\
    end\
    subgraph data["Data"]\
        persistence[Modelos SwiftData]\
        repos[Repositorios]\
    end\
    repos -->|implementa| protocols\
    persistence -->|mapea| entities\
```\
\
- **Domain**: entidades puras (`struct`), protocolos de repositorio, casos de uso y estrategias de scoring. Ning\'fan archivo importa SwiftData \'97 100% testeable con dobles en memoria.\
- **Data**: modelos `@Model` de SwiftData (sufijo `Entity`) e implementaciones de repositorio (`@ModelActor`, thread-safe). Convierte hacia/desde el dominio con `toDomain()` / `fromDomain()`.\
- **App**: composition root, donde se conectan las implementaciones concretas con los casos de uso.\
\
| Principio SOLID | D\'f3nde se aplica |\
|---|---|\
| Single Responsibility | Cada `RecipeScoringStrategy` calcula una \'fanica se\'f1al de negocio |\
| Open/Closed | Una se\'f1al de ranking nueva es un archivo nuevo, sin tocar el use case existente |\
| Liskov Substitution | Todas las estrategias son intercambiables a trav\'e9s del mismo protocolo |\
| Interface Segregation | Repositorios peque\'f1os, uno por agregado (Ingredient, Recipe, Pantry, MealHistory) |\
| Dependency Inversion | `RankRecipesUseCase` depende de protocolos, nunca de SwiftData directamente |\
\
## Stack tecnol\'f3gico\
\
- **Lenguaje**: Swift 5.9+\
- **UI**: SwiftUI (a partir de la Fase 2)\
- **Persistencia**: SwiftData\
- **Concurrencia**: async/await + actors (`@ModelActor`), pensado para Swift 6 strict concurrency\
- **Target**: iOS 17+\
- **Patr\'f3n de dise\'f1o principal**: Strategy Pattern para el motor de ranking\
\
## Estructura del proyecto\
\
```\
FoodMatch/\
\uc0\u9500 \u9472 \u9472  Domain/\
\uc0\u9474    \u9500 \u9472 \u9472  Entities/\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  ExpirationType.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  Ingredient.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  TimingPreference.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  Recipe.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  PantryState.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  UserFilters.swift\
\uc0\u9474    \u9474    \u9492 \u9472 \u9472  MealHistoryEntry.swift\
\uc0\u9474    \u9500 \u9472 \u9472  Repositories/\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  IngredientRepository.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  RecipeRepository.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  PantryRepository.swift\
\uc0\u9474    \u9474    \u9492 \u9472 \u9472  MealHistoryRepository.swift\
\uc0\u9474    \u9492 \u9472 \u9472  UseCases/\
\uc0\u9474        \u9500 \u9472 \u9472  Scoring/\
\uc0\u9474        \u9474    \u9500 \u9472 \u9472  RecipeScoringContext.swift\
\uc0\u9474        \u9474    \u9500 \u9472 \u9472  RecipeScoringStrategy.swift\
\uc0\u9474        \u9474    \u9500 \u9472 \u9472  AvailabilityScorer.swift\
\uc0\u9474        \u9474    \u9500 \u9472 \u9472  UrgencyScorer.swift\
\uc0\u9474        \u9474    \u9500 \u9472 \u9472  VarietyScorer.swift\
\uc0\u9474        \u9474    \u9500 \u9472 \u9472  FreezerFlexibilityScorer.swift\
\uc0\u9474        \u9474    \u9492 \u9472 \u9472  RecipeScoringStrategyProvider.swift\
\uc0\u9474        \u9500 \u9472 \u9472  RecipeRankingResult.swift\
\uc0\u9474        \u9500 \u9472 \u9472  RankRecipesUseCase.swift\
\uc0\u9474        \u9492 \u9472 \u9472  RecordMealSelectionUseCase.swift\
\uc0\u9500 \u9472 \u9472  Data/\
\uc0\u9474    \u9500 \u9472 \u9472  Persistence/\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  IngredientEntity.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  RecipeEntity.swift\
\uc0\u9474    \u9474    \u9500 \u9472 \u9472  PantryStateEntity.swift\
\uc0\u9474    \u9474    \u9492 \u9472 \u9472  MealHistoryEntryEntity.swift\
\uc0\u9474    \u9492 \u9472 \u9472  Repositories/\
\uc0\u9474        \u9500 \u9472 \u9472  SwiftDataIngredientRepository.swift\
\uc0\u9474        \u9500 \u9472 \u9472  SwiftDataRecipeRepository.swift\
\uc0\u9474        \u9500 \u9472 \u9472  SwiftDataPantryRepository.swift\
\uc0\u9474        \u9492 \u9472 \u9472  SwiftDataMealHistoryRepository.swift\
\uc0\u9492 \u9472 \u9472  App/\
    \uc0\u9500 \u9472 \u9472  AppDependencies.swift\
    \uc0\u9492 \u9472 \u9472  FoodMatchApp.swift\
```\
\
## Roadmap\
\
- [x] **Fase 1 \'97 Modelos de datos y motor de ranking din\'e1mico** \uc0\u9989  *(completada)*\
  Entidades de dominio, persistencia SwiftData, repositorios y el algoritmo de scoring ponderado. Detalle completo m\'e1s abajo.\
- [ ] **Fase 2 \'97 Capa de presentaci\'f3n**\
  ViewModels + vistas SwiftUI. Interacci\'f3n tipo swipe sobre `RecipeRankingResult` y pantalla de gesti\'f3n de despensa (mover ingredientes entre nevera y congelador).\
- [ ] **Fase 3 \'97 Enriquecimiento de recetas**\
  Parsing del campo `url` (Reels de Instagram, TikTok) para autocompletar `ingredientIds` al guardar una receta nueva.\
- [ ] **Fase 4 \'97 Notificaciones y alertas**\
  Notificaciones locales cuando un ingrediente `HIGH` lleva varios d\'edas activo sin usarse.\
- [ ] **Fase 5 \'97 Sincronizaci\'f3n**\
  Sync entre dispositivos v\'eda CloudKit (SwiftData lo soporta de forma casi nativa con `ModelContainer` en modo `.automatic`).\
- [ ] **Fase 6 \'97 Tests**\
  Suite de unit tests sobre el motor de ranking con repositorios en memoria \'97 la arquitectura ya est\'e1 preparada para esto desde la Fase 1.\
\
## Fase 1 en detalle\
\
### Modelos de dominio\
\
| Modelo | Responsabilidad |\
|---|---|\
| `Ingredient` | Un ingrediente del cat\'e1logo: categor\'eda, si es perecedero (`ExpirationType`) y si admite congelarse |\
| `Recipe` | Una receta: ingredientes requeridos, nivel de esfuerzo (`lazinessLevel` 1\'965) y si el plato final se puede congelar |\
| `PantryState` | Estado actual de la despensa: qu\'e9 hay activo en nevera frente a en el congelador |\
| `UserFilters` | Preferencias de la sesi\'f3n: esfuerzo m\'e1ximo, `timingPreference` (NOW/TOMORROW) y `cravingMode` |\
| `MealHistoryEntry` | Registro de cu\'e1ndo se cocin\'f3 cada receta, usado para el c\'e1lculo de variedad |\
\
### El motor de ranking\
\
Cuatro estrategias de scoring (Strategy Pattern), cada una devuelve un valor entre 0 y 1, combinadas por peso:\
\
| Estrategia | Peso | Qu\'e9 mide |\
|---|---|---|\
| `AvailabilityScorer` | 40% | Porcentaje de ingredientes de la receta ya disponibles |\
| `UrgencyScorer` | 30% | Cu\'e1ntos ingredientes activos en `HIGH` (perecederos) rescata la receta |\
| `VarietyScorer` | 20% | Cu\'e1nto hace que no se cocina esa receta (cooldown de 10 d\'edas) |\
| `FreezerFlexibilityScorer` | 10% | Si el plato final se puede congelar, para flexibilidad de meal-prep |\
\
**Reglas de negocio clave:**\
- Con `timingPreference = NOW`, solo cuenta lo que ya est\'e1 en la nevera. Con `TOMORROW`, tambi\'e9n lo congelado, porque hay tiempo de descongelar.\
- La urgencia solo se calcula sobre ingredientes de nevera: uno ya congelado est\'e1 a salvo.\
- Con `cravingMode = true` se apagan Disponibilidad y Urgencia, por ser se\'f1ales de despensa, y el ranking se apoya en variedad y flexibilidad de congelaci\'f3n. El filtro de `lazinessLevel` sigue aplicando siempre \'97 el antojo no cambia la energ\'eda disponible ese d\'eda.\
- Sin `cravingMode`, se exige un m\'ednimo de 75% de coincidencia con la despensa (configurable) para no mostrar recetas inviables.\
\
## C\'f3mo ejecutar el proyecto\
\
**Requisitos:**\
- Xcode 15+\
- iOS 17+ como deployment target (por el uso de SwiftData y `@ModelActor`)\
\
**Pasos:**\
1. Clonar el repositorio.\
2. Abrir el proyecto en Xcode.\
3. Seleccionar un simulador de iOS 17+.\
4. Ejecutar con `Cmd + R`.\
\
> De momento el proyecto solo tiene la capa de dominio y datos (Fase 1); la vista ra\'edz es un placeholder hasta la Fase 2.\
\
## Testing\
\
El dise\'f1o con inyecci\'f3n de dependencias (protocolos de repositorio + `RecipeScoringStrategyProvider` inyectable) permite testear `RankRecipesUseCase` con repositorios en memoria, sin arrancar SwiftData ni la UI. La suite de tests llega en la Fase 6.\
\
## Contribuciones\
\
Proyecto personal en desarrollo activo. Sugerencias e ideas son bienvenidas v\'eda Issues.\
\
## Licencia\
\
MIT \'97 pendiente de a\'f1adir el archivo `LICENSE` formal.\
\
## Autor\
\
*Francisco Balagna - {\field{\*\fldinst{HYPERLINK "https://github.com/FranciscoBalagna"}}{\fldrslt https://github.com/FranciscoBalagna}}}