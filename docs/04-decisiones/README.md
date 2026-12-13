# Registro de decisiones (ADR)

Cada decisión importante se documenta en un fichero corto con **contexto**, **decisión**, **alternativas** y **consecuencias**. Las decisiones no se reescriben: si cambian, se añade un ADR nuevo que sustituye al anterior.

| # | Decisión | Área | Estado |
| --- | --- | --- | --- |
| [0001](0001-clean-architecture-con-modulos.md) | Clean Architecture con Domain y Data como módulos de un paquete Swift local | Arquitectura | Aceptada |
| [0002](0002-swiftdata.md) | SwiftData como persistencia local | Datos | Aceptada |
| [0003](0003-ranking-con-strategy.md) | Motor de ranking con Strategy y pesos normalizados | Dominio | Aceptada |
| [0004](0004-reloj-inyectado.md) | El dominio recibe el reloj por parámetro | Dominio | Aceptada |
| [0005](0005-swift-testing-y-ci.md) | Swift Testing y CI en macOS y Linux | Proceso | Aceptada |
| [0006](0006-caducidad-por-item.md) | Caducidad por unidad de despensa (`PantryItem`) y esquema versionado | Dominio y datos | Aceptada |
| [0007](0007-desempate-del-ranking.md) | Desempate del ranking por coincidencia y nombre | Dominio | Aceptada |
| [0008](0008-capa-de-presentacion.md) | Capa de presentación: ViewModels en un módulo propio, inyección desde el composition root y navegación por pestañas | Presentación | Aceptada |
| [0009](0009-motivos-del-ranking.md) | Motivos del ranking: cada estrategia explica su puntuación | Dominio y presentación | Aceptada |
| [0010](0010-archivar-ingredientes-en-uso.md) | Borrar ingredientes sin dejar ids huérfanos: archivar si una receta los usa | Dominio y datos | Aceptada |
| [0011](0011-mostrar-todas-las-recetas.md) | Mostrar todas las recetas: lo que falta ordena, no oculta | Dominio y presentación | Aceptada |
| [0012](0012-hoy-como-mazo-de-cartas.md) | «Hoy» como mazo de cartas: elegir la receta deslizando | Presentación | Aceptada |
| [0013](0013-idioma-del-proyecto.md) | Idioma del proyecto: código en inglés, documentación en español | Proceso | Aceptada |
| [0014](0014-semillas-sin-duplicados-con-icloud.md) | Semillas sin duplicados al sincronizar con iCloud | Datos | Aceptada |

## Plantilla

```markdown
# ADR 00XX · Título en una línea

**Estado:** propuesta | aceptada | sustituida por 00YY

## Contexto
Qué problema hay y qué restricciones importan.

## Decisión
Qué se hace.

## Alternativas
Qué se descartó y por qué.

## Consecuencias
Qué se gana, qué se paga y qué habrá que vigilar.
```
