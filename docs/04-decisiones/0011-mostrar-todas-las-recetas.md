# ADR 0011 · Mostrar todas las recetas: lo que falta ordena, no oculta

**Estado:** aceptada. Sustituye la «coincidencia mínima» de [ADR 0003](0003-ranking-con-strategy.md) y cambia el caso `missingIngredients` de [ADR 0009](0009-motivos-del-ranking.md).

## Contexto
Hasta ahora, fuera del modo antojo, una receta solo aparecía en «Hoy» si había en casa al menos el 75 % de sus ingredientes. Al probar la app con las recetas de ejemplo, en cuanto faltaba algo la receta desaparecía sin explicación. El usuario prefiere verlas todas, ordenadas, y que cada una diga qué le falta: así sabe qué comprar para hacerla.

## Decisión
- **Sin mínimo de coincidencia.** `RankRecipesUseCase` puntúa y devuelve todas las recetas.
- **Primero lo que puedes cocinar ya.** Las recetas se ordenan por grupos de disponibilidad (`availabilityTier`) y, dentro de cada grupo, por score y por los desempates de [ADR 0007](0007-desempate-del-ranking.md):
  0. Lo tienes todo.
  1. Lo tienes todo, pero hay que descongelar algo (solo en «comer ahora»; en «planificar mañana» da tiempo).
  2. Falta 1 ingrediente.
  3. Faltan 2.
  4. Faltan 3.
  5. Faltan 4 o más.

  En pantalla, «Hoy» los agrupa en tres secciones: **Listas para hacer** (0 y 1), **Faltan algunos ingredientes** (2 a 4) e **Incompletas** (5). En modo antojo no hay secciones, porque la despensa no ordena.

  Dentro de cada grupo la urgencia sigue mandando: entre dos recetas a las que les falta un ingrediente, sube la que gasta lo que caduca antes. En modo antojo la despensa no ordena: solo cuenta el score.
- **Lo congelado no «falta».** En «comer ahora», un ingrediente que solo está en el congelador sigue restando en la coincidencia (y en el score), pero se explica como `needsThawing` («Descongela pollo») y no como `missingIngredients`. `RecipeRankingResult` separa `missingIngredientIds` (no está en casa) de `ingredientIdsToThaw` (está congelado).
- **Lo que falta se nombra.** El motivo pasa a ser `missingIngredients(named: [ReasonIngredient], count: Int)`. `count` incluye los ids sin ficha en el catálogo, que no se pueden nombrar.
- **Los motivos de disponibilidad los pone el caso de uso**, no `AvailabilityScorer`, así que salen en todos los modos, también en el antojo. Su orden es una excepción a [ADR 0009](0009-motivos-del-ranking.md): lo que falta y lo que hay que descongelar van siempre primero, para que la etiqueta no quede fuera de las tres que se muestran, y «Lo tienes todo» va al final, porque en el primer grupo ya lo dice la posición y no debe desplazar motivos más útiles como la caducidad.
- **Texto de la etiqueta** (icono de carrito): «Falta: nata», «Faltan: nata y pollo» y, con tres o más, «Faltan 3 ingredientes».
- **Esfuerzo sin límite por ahora.** El filtro de esfuerzo sigue siendo un filtro duro, pero «Hoy» empieza en 5 (sin límite) hasta que haya un control para cambiarlo. Antes empezaba en 3 y ocultaba las recetas de esfuerzo 4 y 5.

## Alternativas
- *Bajar el mínimo (por ejemplo, al 50 %):* sigue ocultando recetas sin decir por qué.
- *Solo el score, sin grupos:* una receta a la que le falta un ingrediente pero gasta algo que caduca hoy podría adelantar a una completa. Es defendible, pero la pregunta de la app es qué se puede comer hoy sin ir a comprar, así que lo que se puede cocinar ya va primero. La urgencia decide dentro de cada grupo.
- *Contar lo congelado como un ingrediente que falta:* es más simple, pero la etiqueta diría «Falta: pollo» con el pollo en el congelador.

## Consecuencias
- «Hoy» nunca está vacío si hay recetas: con la despensa vacía salen todas, cada una con lo que le falta.
- Arriba siempre está lo que se puede cocinar ya, y cada receta dice qué le falta o qué hay que descongelar.
- Con muchas recetas, la lista crecerá. Con el mazo de cartas ([ADR 0012](0012-hoy-como-mazo-de-cartas.md)) se ven una a una, así que el orden importa más que el filtro.
- El modo antojo sigue mostrando todas las recetas ordenadas solo por su score, pero ahora también dice qué falta.
