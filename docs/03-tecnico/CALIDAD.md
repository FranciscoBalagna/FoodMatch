# Calidad y tests

## Cómo se ejecutan

```bash
swift build --package-path FoodMatchCore   # Domain + Data (en macOS)
swift test  --package-path FoodMatchCore   # tests del dominio, de los ViewModels y (en macOS) de los repositorios SwiftData, sin simulador
xcodebuild -project FoodMatch.xcodeproj -scheme FoodMatch \
  -destination 'generic/platform=iOS Simulator' build   # la app
```

Los tests no necesitan simulador. Los tests usan **Swift Testing** (`@Test`, `#expect`) y los repositorios en memoria de `FoodMatchTestSupport`.

## Qué está cubierto

| Suite | Qué protege |
| --- | --- |
| `RankRecipesUseCaseTests` | Filtro de esfuerzo (también en modo antojo), recetas corruptas, todas las recetas aparecen aunque falten ingredientes, `NOW` frente a `TOMORROW`, urgencia, variedad, ventana de historial, normalización del score, caducidad cercana frente a lejana y unidades caducadas |
| `RankingEdgeCaseTests` | Ids repetidos en el catálogo (sin crash, gana el primero), ids huérfanos, ingredientes repetidos dentro de una receta, despensa y catálogo vacíos, historial con fecha futura, entrada más reciente del historial y desempates deterministas |
| `ScoringStrategyTests` | Cada estrategia por separado, pesos que suman 1 y modo antojo sin señales de despensa |
| `EntityTests` | Límites del nivel de esfuerzo y registro del historial |
| `PantryTests` | Días hasta la caducidad, caducado frente a caduca hoy, cambio de día, congelados sin fecha, varias unidades del mismo ingrediente, congelar y descongelar, y `AddPantryItemUseCase` (estimación por vida típica, fecha del envase, ingrediente desconocido) |
| `PantryUseCaseTests` | Estado de caducidad por días y umbrales iguales a los de la urgencia, orden de la nevera (caducado y más cercano primero, sin fecha al final) y del congelador (lo último añadido primero), unidades huérfanas ocultas, quitar, corregir o borrar la fecha, y congelar y descongelar |
| `CreateIngredientUseCaseTests` | Nombre recortado, sin vida típica si es duradero, reutilizar un nombre existente sin distinguir mayúsculas ni tildes, desarchivar uno archivado con el mismo nombre y nombre vacío |
| `DeleteIngredientUseCaseTests` | Borrar quita sus unidades de la despensa; se archiva si alguna receta lo usa y se borra si no; un archivado deja de contar como disponible en el ranking; id inexistente |
| `SeedStarterCatalogUseCaseTests` | El catálogo inicial tiene 50 ids únicos y vidas típicas coherentes, se carga una sola vez, no vuelve si el usuario borra ingredientes y no se mezcla con un catálogo existente |
| `SeedStarterRecipesUseCaseTests` | Las 15 recetas de ejemplo solo usan el catálogo inicial y cubren todos los esfuerzos, se cargan una sola vez, no pisan recetas propias, saltan las que usan un ingrediente borrado, en una instalación nueva se cargan las 15 después del catálogo inicial con todos sus ingredientes encontrados (y ninguna si se intentan cargar antes del catálogo) y con unos pocos alimentos dan un ranking con motivos |
| `PantryFormatterTests` | Etiquetas relativas de caducidad («Caducó ayer», «Caduca hoy», «En 3 días», «15 dic»), congelados, frase para VoiceOver y confirmación de añadido |
| `PantryViewModelTests` | Despensa vacía, secciones por urgencia sin secciones vacías, etiquetas accesibles, solo se congela lo congelable, todo caducado deja solo la sección «Caducado», quitar, congelar, descongelar con fecha propuesta, corregir la fecha sin cerrar el detalle, errores y rango de fechas |
| `AddPantryItemViewModelTests` | Catálogo agrupado y búsqueda sin tildes, añadir en un toque con fecha estimada y confirmación, los congelados al congelador, formulario completo (fecha, sin fecha, congelador), lo no congelable va a la nevera y crear un ingrediente desde la búsqueda |
| `RankingReasonTests` | Motivos de cada estrategia (caducidad dentro de la ventana y la más cercana primero, perecederos sin fecha, qué falta y qué descongelar, variedad por días de calendario, plato congelable), orden por aportación, lo que falta y lo que hay que descongelar siempre primero, lo congelado en `NOW` como «Descongela» y lo que falta también en modo antojo |
| `Availability tiers (ADR 0011)` | Grupos por disponibilidad (completa, hay que descongelar, faltan 1, 2, 3, y 4 o más), score dentro de cada grupo y modo antojo ordenado solo por score |
| `ReasonBadgeTests` | Texto, icono y tono de cada motivo (también «Falta: nata» y «Faltan 3 ingredientes»), lista de ingredientes a descongelar y máximo de tres insignias sin repetir |
| `TodayViewModelTests` | Carga del ranking, tres secciones («Listas para hacer», «Faltan algunos ingredientes» de 1 a 3, «Incompletas» con 4 o más; sin secciones en modo antojo), despensa vacía sin error y con la pista para llenarla (solo si ninguna receta usa nada de casa), descartar una receta hasta que cambian los filtros, elegir una receta (registra el historial con el reloj inyectado y navega al detalle) y error de carga; mazo de cartas: carta actual y contador, «Hoy no» sin historial, deshacer, empezar de nuevo, fin del mazo y elegir por id; un segundo «¡Esta!» mientras se guarda el primero se ignora (una sola entrada en el historial y un solo detalle abierto) y tras un fallo se puede reintentar |
| `RecipeCardTests` | La carta separa ingredientes en casa, por descongelar y que faltan, resume listas largas, línea de esfuerzo y congelación, y no repite «Se puede congelar» |
| `SwiftDataRepositoriesTests` (solo macOS) | Los repositorios SwiftData reales con un contenedor en memoria: guardar y leer cada entidad con todos sus campos, actualizar sin duplicar, borrar un ingrediente y sus unidades de la despensa con un único guardado (y archivarlo si una receta lo usa), y si ese guardado falla con todo preparado, `rollback()` deja la despensa y el catálogo como estaban, la despensa (corregir fecha, congelar, descongelar, quitar, unidad inexistente), el historial y la carga de las semillas en una instalación nueva |

## Garantías

- **Deterministas:** los casos de uso reciben el reloj y el calendario por parámetro, y los tests usan una fecha fija y un calendario en UTC.
- **Fronteras del dominio y de la presentación:** el CI ejecuta los tests también en Linux, donde SwiftData no existe. Si el dominio o los ViewModels llegaran a importarlo, ese job falla.
- **CI en cada PR:** GitHub Actions compila Domain y Data en macOS, ejecuta los tests en macOS y Linux y compila la app iOS con `xcodebuild`.
- **Versiones fijas en el CI:** Xcode 27.2 y Swift 6.4.2, las mismas que en el Mac de desarrollo. El CI usa la imagen `xcode-27` de GitHub y elige Xcode 27.2 con `xcode-select`; en Linux usa la imagen `swift:6.4.2-noble`. Si la versión de Swift no coincide, el job falla. Para actualizar, se cambian `XCODE_VERSION`, `SWIFT_VERSION` y la imagen de Linux en `.github/workflows/ci.yml`, en un mismo PR.

