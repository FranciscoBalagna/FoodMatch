# ADR 0002 · SwiftData como persistencia local

**Estado:** aceptada

## Contexto
La app guarda catálogos pequeños (ingredientes, recetas), una despensa y un historial. Todo vive en el dispositivo y, en el futuro, se quiere sincronizar entre dispositivos.

## Decisión
- SwiftData, con un modelo `@Model` por agregado y sufijo `Entity`.
- Repositorios `@ModelActor` que convierten a entidades de dominio con `toDomain()` / `fromDomain()`.
- iOS 17 como versión mínima.

## Alternativas
- *Core Data*: maduro, pero más verboso y con peor integración con Swift Concurrency.
- *SQLite con GRDB*: control total del SQL, pero añade una dependencia externa y la sincronización habría que construirla.
- *Ficheros JSON*: suficiente hoy, insuficiente para consultas por fecha y para sincronizar.

## Consecuencias
- La sincronización con CloudKit (Fase 5) es casi gratuita, con las restricciones de CloudKit sobre el esquema (propiedades opcionales o con valor por defecto, sin unicidad).
- `@Attribute(.unique)` no es compatible con CloudKit: habrá que revisarlo antes de la Fase 5.
- El esquema debe versionarse (`VersionedSchema`) antes de la primera versión publicada.
