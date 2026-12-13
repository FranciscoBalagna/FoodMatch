# Arquitectura

## 1. Visión general

FoodMatch sigue **Clean Architecture** con cuatro piezas:

| Pieza | Tipo | Depende de | Contiene |
| --- | --- | --- | --- |
| `FoodMatchDomain` | Módulo del paquete `FoodMatchCore` | `Foundation` | Entidades, protocolos de repositorio, casos de uso, estrategias de scoring |
| `FoodMatchData` | Módulo del paquete `FoodMatchCore` | `FoodMatchDomain`, `SwiftData` | Modelos `@Model`, repositorios `@ModelActor`, creación del `ModelContainer` |
| `FoodMatchPresentation` | Módulo del paquete `FoodMatchCore` | `FoodMatchDomain`, `Observation` | ViewModels `@Observable @MainActor`, estados de carga y rutas de navegación |
| App `FoodMatch` | Target de Xcode | Los tres módulos, `SwiftUI` | Composition root (`AppDependencies`) y vistas SwiftUI |

Las dependencias solo apuntan hacia dentro: la app conoce Data, Presentation y Domain; Data y Presentation conocen Domain, pero no se conocen entre sí, y Domain no conoce a nadie. La forma de la capa de presentación está en el [ADR 0008](../04-decisiones/0008-capa-de-presentacion.md). Al ser módulos distintos, una dependencia en sentido contrario **no compila** ([ADR 0001](../04-decisiones/0001-clean-architecture-con-modulos.md)).

## 2. El motor de ranking

`RankRecipesUseCase.execute(filters:)` hace, en orden:

1. Carga en paralelo (`async let`) recetas, ingredientes, despensa e historial de los últimos 30 días.
2. Calcula el conjunto de ingredientes disponibles según `NOW` o `TOMORROW`, sin unidades caducadas, y la caducidad más cercana de cada ingrediente de nevera.
3. Aplica los filtros duros: esfuerzo y recetas sin ingredientes. No hay mínimo de coincidencia: lo que falta pone la receta en un grupo más bajo y se explica en sus motivos ([ADR 0011](../04-decisiones/0011-mostrar-todas-las-recetas.md)).
4. Construye un `RecipeScoringContext` por receta (se calcula una vez y lo comparten todas las estrategias).
5. Suma `peso × score` de cada estrategia activa, normaliza por el peso total y ordena por grupo de disponibilidad y después por score (en modo antojo, solo por score). Los empates se resuelven por coincidencia con la despensa, después por nombre y por último por id ([ADR 0007](../04-decisiones/0007-desempate-del-ranking.md)).

Las estrategias implementan `RecipeScoringStrategy` y las elige un `RecipeScoringStrategyProvider` según el modo ([ADR 0003](../04-decisiones/0003-ranking-con-strategy.md)). El tiempo y el calendario se inyectan ([ADR 0004](../04-decisiones/0004-reloj-inyectado.md)): los días hasta la caducidad se cuentan como días de calendario en la zona horaria del usuario ([ADR 0006](../04-decisiones/0006-caducidad-por-item.md)).

## 3. Persistencia

- SwiftData con un modelo `@Model` por agregado y sufijo `Entity` ([ADR 0002](../04-decisiones/0002-swiftdata.md)).
- La conversión entre modelo y entidad de dominio se hace con `toDomain()` / `fromDomain()`; el dominio nunca ve un `@Model`.
- Cada repositorio es un `@ModelActor`, con su propio `ModelContext` fuera del hilo principal.
- La despensa es una fila por unidad (`PantryItemEntity`).
- Todos los modelos son compatibles con CloudKit: sin `@Attribute(.unique)` y con propiedades opcionales o con valor por defecto. La unicidad del `id` la garantizan los repositorios, que buscan antes de insertar.
- Si la base de datos no se puede abrir al arrancar, la app no se cierra: `AppLaunch` registra el error con `Logger` y muestra `StartupErrorView` («No se pueden abrir tus datos») con un botón para probar otra vez. No se borra nada, así que los datos siguen ahí si el problema desaparece.
- El esquema está versionado: los `@Model` se definen dentro de `FoodMatchSchemaV1` y el resto del módulo los usa con un `typealias`. `FoodMatchMigrationPlan` todavía no tiene etapas. Cada cambio en un `@Model` añade una versión y una etapa, y la V1 queda congelada.

## 4. Concurrencia

Swift 6 en modo estricto. Todas las entidades y protocolos de dominio son `Sendable`; los repositorios son actores.

## 5. Deuda conocida

| Tema | Impacto | Cuándo abordarlo |
| --- | --- | --- |
| «Congelado hace n días» se calcula con `addedAt` | Si algo se añade a la nevera y se congela después, el texto cuenta desde que se añadió | Si en pruebas confunde: guardar la fecha de congelación (cambia el esquema, nivel 3) |
