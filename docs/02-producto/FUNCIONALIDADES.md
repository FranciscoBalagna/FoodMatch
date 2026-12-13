# Funcionalidades

> Estado a diciembre de 2026: existen el dominio, la persistencia y el motor de ranking (Fases 1 y 1.5). La Fase 2 está en marcha: ya hay pestañas Hoy y Despensa, y la Despensa es usable.

## Disponible en el código

| Funcionalidad | Dónde | Notas |
| --- | --- | --- |
| Catálogo de ingredientes (alta, edición, borrado) | `IngredientRepository` | Cada ingrediente indica si es perecedero y si se puede congelar. Al borrarlo se quita de la despensa; si alguna receta lo usa, se archiva en vez de borrarse ([ADR 0010](../04-decisiones/0010-archivar-ingredientes-en-uso.md)) |
| Catálogo de recetas | `RecipeRepository` | Ingredientes, nivel de esfuerzo de 1 a 5, si el plato se puede congelar y enlace opcional. La app trae 15 recetas de ejemplo que se cargan en el primer arranque ([RECETAS-INICIALES.md](RECETAS-INICIALES.md)) |
| Despensa: nevera y congelador | `UseCases/Pantry/` | Varias unidades por ingrediente, cada una con fecha de caducidad opcional (se estima si no se introduce y se puede corregir). Listado por ubicación con estado de caducidad (caducado, úsalo ya, esta semana, más adelante, sin fecha), quitar, corregir la fecha, congelar y descongelar con fecha nueva |
| Ranking de recetas | `RankRecipesUseCase` | Ver reglas abajo |
| Historial de comidas | `RecordMealSelectionUseCase` | Alimenta la señal de variedad |

## Disponible en la app

| Pantalla | Qué se puede hacer | Diseño |
| --- | --- | --- |
| Despensa | Ver la nevera por secciones de urgencia (Caducado, Úsalo ya, Esta semana, Más adelante, Sin fecha) y el congelador; quitar, congelar y descongelar deslizando, con menú contextual o con VoiceOver; corregir la fecha en el detalle | [FLUJO-DESPENSA.md](FLUJO-DESPENSA.md) |
| Añadir a la despensa | Buscar en el catálogo (50 ingredientes cargados en el primer arranque, ver [CATALOGO-INICIAL.md](CATALOGO-INICIAL.md)), añadir en un toque con la fecha estimada (los congelados van al congelador), formulario con fecha o sin fecha y crear un ingrediente que no está | [FLUJO-DESPENSA.md](FLUJO-DESPENSA.md) |
| Hoy | Un mazo de cartas, una receta cada vez en el orden del ranking: a la derecha (o ✓) «¡Esta!» la elige, la abre y la saca del mazo (si no se puede guardar la elección, la carta se queda y se avisa); a la izquierda (o ✕) «Hoy no» la pasa solo por hoy; se puede deshacer un «Hoy no», no una elección. Elegir desde la lista abre la receta sin tocar el mazo. Un selector Cartas/Lista cambia a la lista completa en tres secciones: «Listas para hacer» (lo tienes todo, aunque haya que descongelar algo), «Faltan algunos ingredientes» (de 1 a 3) e «Incompletas» (4 o más). En modo antojo no hay secciones. Se recalcula al volver a la pestaña y al deslizar hacia abajo en la lista | ADR 0008, ADR 0011, ADR 0012 |

## Reglas del ranking

1. **Filtro de esfuerzo:** nunca aparece una receta por encima del nivel de esfuerzo elegido, tampoco en modo antojo. «Hoy» empieza sin límite (5) hasta que haya un control para cambiarlo.
2. **Comer ahora (`NOW`) o planificar mañana (`TOMORROW`):** ahora solo cuenta la nevera; mañana también el congelador. Lo caducado nunca cuenta como disponible.
3. **Todas las recetas, por grupos:** no se oculta ninguna por lo que falte. Van primero las que puedes hacer ya: completas, después las que lo tienen todo pero hay que descongelar algo, luego a las que les faltan 1, 2, 3, y 4 o más. Dentro de cada grupo manda la puntuación. Al comer ahora, lo congelado sale como «Descongela pollo», no como «Falta». En modo antojo se ordena solo por puntuación ([ADR 0011](../04-decisiones/0011-mostrar-todas-las-recetas.md)).
4. **Puntuación:** disponibilidad 40 %, urgencia 30 %, variedad 20 % y flexibilidad de congelación 10 %. La urgencia usa la fecha de caducidad más cercana de cada ingrediente de nevera: máxima si caduca hoy o mañana y nula a partir de 7 días. Sin fecha, se estima por perecedero o duradero.
5. **Modo antojo:** ignora la despensa y puntúa solo por variedad (70 %) y congelación (30 %).
6. **Empates:** dentro del mismo grupo y con la misma puntuación sale antes la receta con más ingredientes en casa; si siguen empatadas, por orden alfabético.
7. **Motivos:** cada receta explica por qué sale en su posición (caduca pronto, lo tienes todo, hay que descongelar, hace tiempo que no la haces…), ordenados por lo que más aportó al score (ADR 0009). Lo que falta y lo que hay que descongelar van siempre primero, también en modo antojo, y «Lo tienes todo» al final (ADR 0011).

## Próximas fases

Ver el [roadmap del README](../../README.md#roadmap).
