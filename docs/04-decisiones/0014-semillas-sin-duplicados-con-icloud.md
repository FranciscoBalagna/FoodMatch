# ADR 0014 · Semillas sin duplicados al sincronizar con iCloud

**Estado:** aceptada

## Contexto
En el primer arranque la app carga el catálogo inicial (50 ingredientes) y las 15 recetas de ejemplo. Las dos «semillas» tienen ids fijos (`eggs`, `starter_carbonara`), y la marca de «ya sembrado» se guarda en `UserDefaults` (`onboarding.catalogSeeded`, `onboarding.recipesSeeded`).

Hoy funciona porque solo hay un dispositivo. En la Fase 5 los datos se sincronizarán con iCloud (CloudKit), y entonces aparecen dos problemas:

1. **`UserDefaults` es de cada dispositivo.** Si el usuario instala la app en el iPhone y en el iPad, los dos se ven «sin sembrar» y los dos cargan las semillas.
2. **CloudKit no admite `@Attribute(.unique)`** ([ADR 0006](0006-caducidad-por-item.md)). Hoy la unicidad del `id` la garantizan los repositorios buscando antes de insertar, pero eso solo mira la base de datos local. Cuando lleguen las filas del otro dispositivo, habrá dos `eggs` y dos `starter_carbonara`.

Lo mismo pasa si el usuario borra la app y la vuelve a instalar: `UserDefaults` se borra, la app siembra otra vez y luego llegan de iCloud las filas antiguas.

## Decisión
Tres piezas, de la más importante a la menos:

1. **Deduplicar por id al recibir cambios.** Un paso de limpieza en la capa de datos agrupa las filas por `id` y deja una sola por grupo. Se ejecuta al arrancar y cada vez que llegan cambios de iCloud. Como las relaciones son por id (texto) y no por referencia, quitar una fila repetida no rompe recetas ni despensa.
2. **Qué fila se queda.** Para las semillas, la que el usuario haya editado (si renombró «Huevos» o archivó un ingrediente, se conserva su versión). Si ninguna está editada, son iguales y da igual cuál. Para eso los modelos ganan un campo `updatedAt` en el siguiente cambio de esquema.
3. **La marca de «ya sembrado» viaja con los datos.** Se guarda también en la base de datos sincronizada (por ejemplo, un registro `SeedState` con la versión de semillas cargada). `UserDefaults` sigue como atajo para no consultar la base de datos en cada arranque.

La pieza 1 es la que de verdad evita duplicados. Las piezas 2 y 3 reducen cuántas veces hace falta.

## Alternativas
- *Solo mover la marca a iCloud (pieza 3 sin la 1):* no basta. Dos dispositivos sin conexión siembran a la vez antes de ver la marca del otro.
- *Esperar a la primera sincronización antes de sembrar:* CloudKit no avisa de forma fiable de que «ya ha terminado de bajar todo». El primer arranque sin conexión se quedaría sin catálogo.
- *No sembrar si hay cuenta de iCloud:* el usuario nuevo con iCloud no tendría catálogo ni recetas para probar la app.
- *Semillas fuera de la base de datos (solo en el código):* evita duplicados, pero el usuario ya no podría editar ni archivar los ingredientes del catálogo ([ADR 0010](0010-archivar-ingredientes-en-uso.md)).

## Consecuencias
- Nada cambia hasta la Fase 5: hoy no hay sincronización y los ids fijos ya bastan.
- El paso de deduplicar necesita tests propios en el target de tests de Data (con dos filas con el mismo id en un contenedor en memoria).
- Añadir `updatedAt` y `SeedState` será una V2 del esquema, con su etapa de migración.
- Pendiente de decidir si la deduplicación también vale para datos del usuario (dos ingredientes creados con el mismo nombre en dos dispositivos). Este ADR solo cubre las semillas, que tienen ids fijos.
