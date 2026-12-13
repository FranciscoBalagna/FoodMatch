# ADR 0008 · Capa de presentación: ViewModels en un módulo propio, inyección desde el composition root y navegación por pestañas

**Estado:** aceptada

## Contexto
La Fase 2 añade la interfaz: la pantalla «Hoy» (recetas ordenadas con interacción tipo swipe sobre `RecipeRankingResult`) y la pantalla de despensa (añadir con caducidad estimada, corregir la fecha y mover entre nevera y congelador). Hay que decidir dónde vive la presentación, cómo recibe los casos de uso y cómo se navega, antes de escribir la primera vista.

Restricciones:
- La presentación puede usar `Domain` y `SwiftUI`, pero nunca `SwiftData` ni `Data` ([ADR 0001](0001-clean-architecture-con-modulos.md)). Hoy esa regla solo se puede revisar a mano.
- Cero dependencias externas si Apple ya lo resuelve: Observation, `NavigationStack`, `@Environment`.
- Swift 6 en modo estricto: lo que toca la interfaz corre en el `MainActor` y los repositorios son actores.
- El dominio no lee el reloj ni el calendario del sistema ([ADR 0004](0004-reloj-inyectado.md)).
- Los ViewModels deben poder testearse con `swift test`, sin simulador, igual que el motor de ranking ([ADR 0005](0005-swift-testing-y-ci.md)).

## Decisión

### 1. Un módulo `FoodMatchPresentation` para los ViewModels
- Nuevo target en `FoodMatchCore` que depende solo de `FoodMatchDomain` (y de `Observation`, que viene con Swift).
- Contiene los ViewModels, sus estados y los tipos de navegación. **No contiene vistas.**
- Las vistas SwiftUI viven en el target de la app, organizadas por pantalla (`Features/Today/`, `Features/Pantry/`).
- Así el compilador impide que un ViewModel importe `FoodMatchData` o `SwiftData`, y el job de Linux del CI compila y testea los ViewModels igual que el dominio.

### 2. Forma de un ViewModel
- `@Observable @MainActor final class`, uno por pantalla (`TodayViewModel`, `PantryViewModel`, `AddPantryItemViewModel`).
- Recibe por `init` los casos de uso que necesita (los `struct` de dominio actuales) y, si hace falta, el reloj y el calendario. Nunca recibe un repositorio de `Data` ni un `ModelContext`.
- Expone un estado explícito, por ejemplo `enum LoadState<Value> { case idle, loading, loaded(Value), failed(String) }`, y métodos de intención (`load()`, `select(recipe:)`, `discard(recipe:)`, `moveToFreezer(itemId:)`…).
- Prepara los datos para la vista (textos como «caduca mañana», orden, agrupación por ubicación) para que las vistas no tengan lógica y esa preparación quede cubierta por tests.

### 3. Inyección desde `AppDependencies`
- `AppDependencies` pasa de `enum` con funciones estáticas a una `@MainActor final class` que se crea **una vez** en `FoodMatchApp` con el `ModelContainer`.
- Crea `SwiftDataRepositories` una sola vez (hoy cada función crea los suyos, con un actor y un `ModelContext` distintos por llamada) y fija el reloj (`{ .now }`) y el calendario (`.autoupdatingCurrent`). Los valores por defecto `{ .now }` y `.current` de los casos de uso dejan de usarse en producción.
- Expone fábricas de ViewModels: `makeTodayViewModel()`, `makePantryViewModel()`…
- La vista raíz la recibe por `init` y crea con `@State` los ViewModels de cada pestaña. Las pantallas más profundas (sheets, detalle) la leen del entorno con una clave propia (`@Entry var dependencies`) y crean ahí su ViewModel.
- Para previews existe `AppDependencies.preview()`, construida sobre un `ModelContainer` en memoria, nunca sobre el almacén real.

### 4. Sin `@Query` en las vistas
- Las vistas no leen SwiftData directamente. Los datos llegan siempre a través de un caso de uso.
- Consecuencia: no hay refresco automático. El ViewModel recarga en `.task` al aparecer la pantalla y después de cada acción que cambia datos. Si en la Fase 5 llegan cambios de CloudKit, se añadirá una señal de «la despensa cambió» expuesta como protocolo de dominio.

### 5. Navegación por pestañas con rutas tipadas
- Raíz: `TabView` con dos pestañas, **Hoy** y **Despensa**. Cada una tiene su propio `NavigationStack(path:)`.
- Cada pestaña define un `enum` de rutas `Hashable` (`TodayRoute.recipeDetail(id:)`, `PantryRoute.ingredient(id:)`) y las resuelve con `navigationDestination(for:)`. El `path` vive en el ViewModel de la pestaña, así la navegación se puede testear.
- Las acciones cortas (añadir unidad, corregir fecha, descongelar) son *sheets*, no pantallas del stack.
- No hay coordinador global: con dos pestañas no compensa.

### 6. Tests
- Nuevo target `FoodMatchPresentationTests`, con Swift Testing y los mismos repositorios en memoria y reloj fijo.
- Los repositorios en memoria y los fixtures pasan a un target de soporte (`FoodMatchTestSupport`) compartido por los dos targets de tests. No es un producto del paquete: la app no lo ve.
- Accesibilidad (VoiceOver, Dynamic Type) se revisa en las vistas; las etiquetas accesibles se generan en el ViewModel y se testean ahí.

## Alternativas
- *Todo en el target de la app (vistas y ViewModels):* es lo más directo y es lo que hacen la mayoría de proyectos pequeños, pero la regla «la presentación no ve SwiftData» vuelve a depender de revisar a mano, y testear un ViewModel exige un target de tests de Xcode y simulador.
- *Vistas con `@Query` y sin ViewModels:* menos código y refresco automático, pero acopla cada pantalla a SwiftData, se salta los casos de uso (el ranking no se puede hacer con `@Query`) y deja la lógica de presentación sin tests.
- *The Composable Architecture u otra librería de arquitectura:* da un patrón completo de estado y navegación, pero añade una dependencia grande y una curva de aprendizaje para dos pantallas, y Observation ya cubre lo que se necesita.
- *Contenedor de dependencias o service locator global:* evita pasar dependencias, pero oculta qué necesita cada ViewModel y complica los tests. Inyectar por `init` deja la dependencia escrita en la firma.

## Consecuencias
- El compilador protege la frontera Presentación → Dominio igual que ya protege Dominio y Datos.
- Los ViewModels se testean en segundos y también en el job de Linux.
- Hay un módulo más que mantener y las vistas tienen que importar `FoodMatchPresentation`.
- Al no usar `@Query`, refrescar es responsabilidad del ViewModel: si se olvida una recarga, la pantalla se queda desactualizada. Los tests de cada intención deben comprobar el estado después de la acción.
- `AppDependencies` crece con una fábrica por pantalla; si pasa de unas diez, se valorará dividirla por *feature*.
- A vigilar: que el job de Linux siga compilando `FoodMatchPresentation` (Observation forma parte de la toolchain de Swift, pero hay que confirmarlo en el CI al añadir el módulo).
- Pendiente de decidir aparte (nivel 3): cómo explica el ranking por qué sale primero una receta. Hoy `RecipeRankingResult` no trae los motivos, y la pantalla «Hoy» los va a necesitar.
