# ADR 0006 · Caducidad por unidad de despensa (`PantryItem`)

**Estado:** aceptada

## Contexto
La despensa es hoy una única fila con dos listas de ids (`activeIngredientIds` y `frozenIngredientIds`). La urgencia del ranking solo sabe si un ingrediente es perecedero o duradero, así que un yogur que caduca mañana puntúa igual que uno que caduca en dos semanas. Tampoco se pueden tener dos unidades del mismo ingrediente con fechas distintas, ni explicar al usuario por qué sale primero una receta («usa la nata, caduca en 2 días»).

Restricciones:
- El dominio sigue sin conocer SwiftData ni leer `Date.now` ([ADR 0004](0004-reloj-inyectado.md)).
- El esquema debe poder sincronizarse con CloudKit en la Fase 5: propiedades opcionales o con valor por defecto y sin `@Attribute(.unique)` ([ADR 0002](0002-swiftdata.md)).
- No hay ninguna versión publicada, así que no hay datos de usuarios que migrar.

## Decisión

### Dominio
- `StorageLocation`: `fridge` | `freezer`.
- `PantryItem` (struct `Sendable`, `Equatable`): `id`, `ingredientId`, `location`, `addedAt`, `expiresAt: Date?`.
- `PantryState` pasa a ser `items: [PantryItem]`, con propiedades calculadas para los ids en nevera y en congelador. Desaparece `lastUpdated` y, con él, el `.now` de `PantryState.empty`.
- Puede haber varias unidades del mismo ingrediente. Un ingrediente está disponible si tiene al menos una unidad no caducada en la ubicación que cuenta (`NOW`: nevera; `TOMORROW`: nevera y congelador).
- `PantryRepository` trabaja con unidades: `add(_:)`, `moveToFreezer(itemId:)`, `moveToFridge(itemId:expiresAt:)`, `remove(itemId:)`.
- Introducir la fecha nunca es obligatorio. `Ingredient` gana `defaultShelfLifeDays: Int?` (vida típica en nevera por tipo de alimento). Al añadir una unidad sin fecha, un caso de uso `AddPantryItemUseCase` propone `expiresAt = addedAt + defaultShelfLifeDays`, que el usuario puede corregir con un toque. Se guarda la fecha resultante; si el ingrediente no tiene vida típica, `expiresAt` queda vacía.
- Al congelar se conserva `expiresAt`, pero no cuenta. Al descongelar, el usuario indica la nueva fecha (o ninguna), porque la del envase ya no vale.

### Ranking
- `RecipeScoringContext` incluye, por ingrediente de nevera, la fecha de caducidad más cercana.
- `UrgencyScorer` con fecha conocida: urgencia 1 si caduca hoy o mañana, y baja de forma lineal hasta 0 a los 7 días. Los días se cuentan por día de calendario desde el `now` inyectado.
- Sin fecha: se mantiene la tabla actual (perecedero no congelable 1,0; perecedero congelable 0,6; duradero 0).
- Las unidades caducadas no cuentan como disponibles: no se recomienda cocinar con algo caducado. Siguen en la despensa para que el usuario las retire.
- Los pesos no cambian (disponibilidad 40 %, urgencia 30 %, variedad 20 %, congelación 10 %).

### Persistencia
- `PantryItemEntity` (`@Model`, una fila por unidad) sustituye a la fila única `PantryStateEntity`.
- Todas las propiedades son opcionales o tienen valor por defecto, sin `.unique`.
- Se empieza a versionar el esquema ya: `FoodMatchSchemaV1` con el modelo nuevo y un `SchemaMigrationPlan` vacío. Como no hay versión publicada, no se migra la fila antigua.

## Alternativas
- *Solo días de vida por ingrediente (`shelfLifeDays` en `Ingredient` y solo `addedAt` en la despensa)*: menos cambios, pero siempre estima y no permite corregir con la fecha real del envase ni tener dos unidades con fechas distintas. Se aprovecha como valor por defecto, no como única fuente.
- *Mantener la fila única con un diccionario `ingredientId → fecha`*: evita una tabla nueva, pero sigue sin admitir varias unidades, los arrays de la fila única se llevan mal con la resolución de conflictos de CloudKit y mezcla dos responsabilidades en un registro.
- *Dejar la caducidad para después de la Fase 2*: la interfaz de despensa se diseñaría sobre un modelo que va a cambiar, y el cambio de esquema sería más caro.

## Consecuencias
- La urgencia por fin refleja el riesgo real de tirar comida y el ranking se puede explicar con fechas.
- Cambia la API de `PantryRepository`, los repositorios en memoria de los tests y los fixtures.
- Hacen falta tests nuevos: caducado hoy, mañana, a 7 días o más, sin fecha, unidad caducada que no cuenta, varias unidades del mismo ingrediente, congelar y descongelar, y el cambio de día.
- Queda cerrada la deuda «Esquema de SwiftData sin versionar».
- A vigilar: la zona horaria al contar días de calendario (se usa el `Calendar` inyectado junto al reloj).
