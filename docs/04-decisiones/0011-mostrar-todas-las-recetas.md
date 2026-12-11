# ADR 0011 · Mostrar todas las recetas: lo que falta ordena, no oculta

**Estado:** aceptada. Sustituye la «coincidencia mínima» de [ADR 0003](0003-ranking-con-strategy.md) y cambia el caso `missingIngredients` de [ADR 0009](0009-motivos-del-ranking.md).

## Contexto
Hasta ahora, fuera del modo antojo, una receta solo aparecía en «Hoy» si había en casa al menos el 75 % de sus ingredientes. Al probar la app con las recetas de ejemplo, en cuanto faltaba algo la receta desaparecía sin explicación. El usuario prefiere verlas todas, ordenadas, y que cada una diga qué le falta: así sabe qué comprar para hacerla.

## Decisión
- **Sin mínimo de coincidencia.** `RankRecipesUseCase` puntúa y devuelve todas las recetas. La disponibilidad sigue pesando un 40 % en el score, así que las que tienes completas suben y las que no tienes casi nada bajan al final.
- **Lo que falta se nombra.** El motivo pasa a ser `missingIngredients(named: [ReasonIngredient], count: Int)`. `count` incluye los ids sin ficha en el catálogo, que no se pueden nombrar.
- **Lo que falta va siempre primero** entre los motivos de una receta, aunque otra señal aportara más al score. Es la excepción a la regla de orden de ADR 0009: si no, la etiqueta podría quedar fuera de las tres que se muestran.
- **Texto de la etiqueta** (tono de aviso, icono de carrito): «Falta: nata», «Faltan: nata y pollo» y, con tres o más, «Faltan 3 ingredientes».
- **Esfuerzo sin límite por ahora.** El filtro de esfuerzo sigue siendo un filtro duro, pero «Hoy» empieza en 5 (sin límite) hasta que haya un control para cambiarlo. Antes empezaba en 3 y ocultaba las recetas de esfuerzo 4 y 5.

## Alternativas
- *Bajar el mínimo (por ejemplo, al 50 %):* sigue ocultando recetas sin decir por qué.
- *Tres bloques fijos (completas, a las que les faltan 1 o 2, el resto):* es más rígido que el score. Una receta a la que le falta un ingrediente pero gasta algo que caduca mañana debe poder adelantar a una completa sin urgencia.

## Consecuencias
- «Hoy» nunca está vacío si hay recetas: con la despensa vacía salen todas, cada una con lo que le falta.
- Con muchas recetas, la lista crecerá. Cuando llegue el swipe se verá una a una, así que el orden importa más que el filtro.
- En «comer ahora», lo que está en el congelador cuenta como «falta». La etiqueta dice «Falta: guisantes congelados» aunque estén en el congelador. Se puede afinar más adelante con un motivo propio («Está en el congelador»).
- El modo antojo no cambia: ya mostraba todas las recetas.
