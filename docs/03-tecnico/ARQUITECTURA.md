# Arquitectura

## 1. Visión general

FoodMatch sigue **Clean Architecture** con tres piezas:

| Pieza | Tipo | Depende de | Contiene |
| --- | --- | --- | --- |
| `FoodMatchDomain` | Módulo del paquete `FoodMatchCore` | `Foundation` | Entidades, protocolos de repositorio, casos de uso, estrategias de scoring |
| `FoodMatchData` | Módulo del paquete `FoodMatchCore` | `FoodMatchDomain`, `SwiftData` | Modelos `@Model`, repositorios `@ModelActor`, creación del `ModelContainer` |
| App `FoodMatch` | Target de Xcode | Ambos módulos, `SwiftUI` | Composition root y, desde la Fase 2, la presentación |

Las dependencias solo apuntan hacia dentro: la app conoce Data y Domain, Data conoce Domain y Domain no conoce a nadie. Al ser módulos distintos, una dependencia en sentido contrario **no compila** ([ADR 0001](../04-decisiones/0001-clean-architecture-con-modulos.md)).

## 2. El motor de ranking

`RankRecipesUseCase.execute(filters:)` hace, en orden:

1. Carga en paralelo (`async let`) recetas, ingredientes, despensa e historial de los últimos 30 días.
2. Calcula el conjunto de ingredientes disponibles según `NOW` o `TOMORROW`.
3. Aplica los filtros duros: esfuerzo, recetas sin ingredientes y coincidencia mínima.
4. Construye un `RecipeScoringContext` por receta (se calcula una vez y lo comparten todas las estrategias).
5. Suma `peso × score` de cada estrategia activa, normaliza por el peso total y ordena.

Las estrategias implementan `RecipeScoringStrategy` y las elige un `RecipeScoringStrategyProvider` según el modo ([ADR 0003](../04-decisiones/0003-ranking-con-strategy.md)). El tiempo se inyecta ([ADR 0004](../04-decisiones/0004-reloj-inyectado.md)).

## 3. Persistencia

- SwiftData con un modelo `@Model` por agregado y sufijo `Entity` ([ADR 0002](../04-decisiones/0002-swiftdata.md)).
- La conversión entre modelo y entidad de dominio se hace con `toDomain()` / `fromDomain()`; el dominio nunca ve un `@Model`.
- Cada repositorio es un `@ModelActor`, con su propio `ModelContext` fuera del hilo principal.
- La despensa es una única fila (`PantryStateEntity`) que se crea vacía en el primer acceso.

## 4. Concurrencia

Swift 6 en modo estricto. Todas las entidades y protocolos de dominio son `Sendable`; los repositorios son actores.

## 5. Deuda conocida

| Tema | Impacto | Cuándo abordarlo |
| --- | --- | --- |
| La despensa no guarda fechas de caducidad, solo perecedero / duradero | La urgencia no distingue un yogur que caduca mañana de uno que caduca en dos semanas | Antes de la Fase 2: cambia el esquema de SwiftData |
| `Dictionary(uniqueKeysWithValues:)` en el ranking | Se rompe si hay ids de ingrediente duplicados | Con la siguiente tarea del motor |
| Empates de score sin orden estable | El orden de recetas empatadas puede variar entre ejecuciones | Con la siguiente tarea del motor |
| Borrar un ingrediente no limpia la despensa ni las recetas | Quedan ids huérfanos | Con la pantalla de catálogo (Fase 2) |
| Esquema de SwiftData sin versionar | Migraciones difíciles tras publicar | Antes de la primera versión en TestFlight |
