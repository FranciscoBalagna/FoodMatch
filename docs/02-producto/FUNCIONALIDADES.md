# Funcionalidades

> Estado a diciembre de 2026: existen el dominio, la persistencia y el motor de ranking (Fases 1 y 1.5). La interfaz llega en la Fase 2.

## Disponible en el código

| Funcionalidad | Dónde | Notas |
| --- | --- | --- |
| Catálogo de ingredientes (alta, edición, borrado) | `IngredientRepository` | Cada ingrediente indica si es perecedero y si se puede congelar |
| Catálogo de recetas | `RecipeRepository` | Ingredientes, nivel de esfuerzo de 1 a 5, si el plato se puede congelar y enlace opcional |
| Despensa: nevera y congelador | `UseCases/Pantry/` | Varias unidades por ingrediente, cada una con fecha de caducidad opcional (se estima si no se introduce y se puede corregir). Listado por ubicación con estado de caducidad (caducado, úsalo ya, esta semana, más adelante, sin fecha), quitar, corregir la fecha, congelar y descongelar con fecha nueva |
| Ranking de recetas | `RankRecipesUseCase` | Ver reglas abajo |
| Historial de comidas | `RecordMealSelectionUseCase` | Alimenta la señal de variedad |

## Reglas del ranking

1. **Filtro de esfuerzo:** nunca aparece una receta por encima del nivel de esfuerzo elegido, tampoco en modo antojo.
2. **Comer ahora (`NOW`) o planificar mañana (`TOMORROW`):** ahora solo cuenta la nevera; mañana también el congelador. Lo caducado nunca cuenta como disponible.
3. **Coincidencia mínima:** fuera del modo antojo, se ocultan las recetas con menos del 75 % de ingredientes disponibles.
4. **Puntuación:** disponibilidad 40 %, urgencia 30 %, variedad 20 % y flexibilidad de congelación 10 %. La urgencia usa la fecha de caducidad más cercana de cada ingrediente de nevera: máxima si caduca hoy o mañana y nula a partir de 7 días. Sin fecha, se estima por perecedero o duradero.
5. **Modo antojo:** ignora la despensa y puntúa solo por variedad (70 %) y congelación (30 %).
6. **Empates:** con la misma puntuación sale antes la receta con más ingredientes en casa; si siguen empatadas, por orden alfabético.

## Próximas fases

Ver el [roadmap del README](../../README.md#roadmap).
