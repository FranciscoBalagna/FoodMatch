# ADR 0009 · Motivos del ranking: cada estrategia explica su puntuación

**Estado:** aceptada

## Contexto
La promesa de FoodMatch es «¿qué como hoy con lo que ya tengo, sin tirar comida?». Para que el usuario se fíe del orden, tiene que ver **por qué** sale primero una receta: «la nata caduca mañana», «lo tienes todo», «hace tres semanas que no la haces». Hoy `RecipeRankingResult` solo trae el score, el porcentaje de coincidencia y los ingredientes que faltan.

La idea es mostrar esos motivos de forma visual (colores e iconos) en la pantalla «Hoy». El aspecto lo decide Product, pero el contenido tiene que salir del motor, porque es quien sabe por qué ha puntuado cada receta.

Restricciones:
- El motor de ranking sigue el patrón Strategy con pesos normalizados ([ADR 0003](0003-ranking-con-strategy.md)). Una señal nueva no debería obligar a tocar el caso de uso.
- El dominio no sabe nada de colores, iconos ni textos: eso es presentación ([ADR 0008](0008-capa-de-presentacion.md)).
- El color no puede ser la única pista (accesibilidad): cada motivo también lleva icono y texto, y se lee con VoiceOver.

## Decisión

### Dominio
- Nuevo `enum RankingReason: Equatable, Sendable` con motivos estructurados, sin texto:
  - `expiresSoon(_ ingredient: ReasonIngredient, daysLeft:)`: un ingrediente de la nevera caduca en los próximos días.
  - `usesPerishable(_ ingredient: ReasonIngredient)`: un ingrediente perecedero sin fecha conocida.
  - `allIngredientsAvailable` / `missingIngredients(count:)` (cambiado en [ADR 0011](0011-mostrar-todas-las-recetas.md): ahora nombra lo que falta y va siempre primero).
  - `needsThawing([ReasonIngredient])`: en modo `TOMORROW`, la receta usa algo del congelador.
  - `notCookedRecently(daysAgo:)` (`nil` si nunca se ha cocinado) / `cookedRecently(daysAgo:)`.
  - `freezerFriendlyDish`: el plato se puede congelar.
- `RecipeScoringStrategy` gana `func reasons(for context: RecipeScoringContext) -> [RankingReason]`, con una implementación por defecto que devuelve `[]`. Cada estrategia explica **su** señal (`UrgencyScorer`, caducidad; `VarietyScorer`, historial…). El cálculo del score no cambia.
- Los motivos que nombran un ingrediente llevan su id y su nombre (`ReasonIngredient`), para que la interfaz pueda redactarlos sin cargar el catálogo.
- `RecipeScoringContext` añade `availableIds` (lo que cuenta según `NOW` o `TOMORROW`). Con él, `AvailabilityScorer` explica qué falta y qué hay que descongelar.
- `RecipeRankingResult` añade `reasons: [RankingReason]`, ordenados por cuánto aportó cada estrategia (`peso × score`). Si dos aportan lo mismo, se mantiene el orden del provider, así el resultado es determinista.
- En modo antojo no entran la disponibilidad ni la urgencia, así que tampoco sus motivos: la receta se explica solo por variedad y congelación.
- Los pesos y las reglas del ranking no cambian.

### Presentación
- `FoodMatchPresentation` traduce cada motivo a un `ReasonBadge` con texto, nombre de icono (SF Symbol) y un tono (`urgent`, `positive`, `neutral`, `warning`). Esa traducción se testea con Swift Testing. (`positive` se quitó al aplicar [JERARQUIA-TEXTO.md](../02-producto/JERARQUIA-TEXTO.md): lo bueno va en gris con su símbolo.)
- Las vistas solo convierten el tono en color y muestran como mucho dos o tres insignias por receta. La paleta y la forma concretas las decide Product.

## Alternativas
- *Un «explicador» aparte que deduce los motivos del contexto después de puntuar:* no toca las estrategias, pero duplica su lógica y puede desincronizarse (la explicación dice «caduca pronto» con unos umbrales distintos de los que usó la urgencia).
- *Calcular los motivos en el ViewModel:* la presentación tendría que conocer las reglas del ranking, y esas reglas quedarían fuera de los tests del dominio.
- *Cambiar `score(for:)` para que devuelva el score y los motivos juntos:* es lo más explícito, pero obliga a reescribir todas las estrategias y sus tests de golpe. La función aparte con valor por defecto permite migrar estrategia a estrategia.
- *Solo un color por receta según su score:* es más simple, pero no explica nada: el usuario ve que está arriba, no por qué.

## Consecuencias
- El ranking se puede explicar y la explicación sale de la misma regla que puntuó, así que no puede contradecirla.
- Una estrategia nueva trae sus motivos en el mismo fichero.
- `RecipeRankingResult` crece y los tests del motor pasan a comprobar también los motivos (caduca mañana, sin fecha, hay que descongelar, nunca cocinada…).
- A vigilar: no saturar la tarjeta de la receta. El orden por aportación y el límite de insignias lo resuelven, pero hay que validarlo con Product.
