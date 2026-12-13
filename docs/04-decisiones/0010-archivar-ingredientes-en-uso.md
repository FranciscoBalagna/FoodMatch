# ADR 0010 · Borrar ingredientes sin dejar ids huérfanos: archivar si una receta los usa

**Estado:** aceptada

## Contexto
Las recetas y las unidades de la despensa apuntan a los ingredientes por id. Si se borra un ingrediente del catálogo, esos ids quedan huérfanos: la receta nombra algo que ya no existe y la despensa guarda unidades que no se pueden mostrar. Hasta ahora el ranking y la despensa los toleraban (los contaban como «falta» o los ocultaban), pero el dato quedaba sucio.

Restricciones:
- El esquema debe seguir siendo compatible con CloudKit en la Fase 5 ([ADR 0006](0006-caducidad-por-item.md)): en la sincronización, los borrados son más delicados que los cambios de un campo.
- Las recetas son trabajo del usuario: borrar un ingrediente no debería estropearlas sin avisar.

## Decisión
- `Ingredient` gana `isArchived: Bool` (por defecto `false`), y su modelo `IngredientEntity`, `isArchived: Bool = false`. Se añade a la V1 del esquema porque todavía no hay ninguna versión publicada.
- Un caso de uso `DeleteIngredientUseCase`:
  1. Quita **siempre** las unidades de ese ingrediente de la despensa.
  2. Si alguna receta lo usa, lo **archiva** y devuelve `.archived(recipeCount:)`. Si no, lo **borra** y devuelve `.deleted`.
- Un ingrediente archivado no aparece en el catálogo ni en el buscador al añadir a la despensa, pero las recetas lo siguen nombrando. En el ranking cuenta como «falta», porque ya no hay unidades en casa.
- Si el usuario vuelve a crear un ingrediente con el mismo nombre que uno archivado, `CreateIngredientUseCase` lo desarchiva en lugar de crear un duplicado.

## Alternativas
- *Impedir el borrado mientras se use:* es lo más seguro para los datos, pero obliga al usuario a ir receta por receta antes de poder borrar.
- *Borrar en cascada (el ingrediente, sus unidades y su id dentro de cada receta):* deja todo limpio, pero cambia recetas sin que el usuario lo vea y puede dejarlas incompletas o vacías.

## Consecuencias
- Desaparecen los ids huérfanos que causaba el borrado de ingredientes.
- Las recetas no cambian nunca por borrar un ingrediente.
- Los archivados se acumulan en la base de datos. Son pocos y pequeños; si algún día molestan, se pueden borrar los que ya no use ninguna receta.
- Durante el desarrollo, el almacén del simulador creado antes de este cambio no tiene el campo nuevo: hay que borrar la app del simulador una vez.
- Pendiente para la pantalla de catálogo: explicar al usuario qué ha pasado («Se ha archivado porque lo usan 2 recetas»).
