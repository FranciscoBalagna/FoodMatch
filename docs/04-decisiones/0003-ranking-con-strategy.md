# ADR 0003 · Motor de ranking con Strategy y pesos normalizados

**Estado:** aceptada

## Contexto
El orden de las recetas combina varias señales (disponibilidad, urgencia, variedad, congelación) que van a cambiar y crecer. El modo antojo usa un subconjunto distinto de señales.

## Decisión
- Cada señal es un tipo que implementa `RecipeScoringStrategy`, tiene un peso y devuelve un valor en `0...1`.
- `RecipeScoringStrategyProvider` decide qué estrategias y qué pesos se usan en cada modo.
- El score final es `Σ(peso × score) / Σ(pesos)`, así que siempre queda en `0...1` aunque cambien los pesos.
- Los filtros duros (esfuerzo, coincidencia mínima) se aplican antes de puntuar y no son estrategias. La coincidencia mínima se quitó en [ADR 0011](0011-mostrar-todas-las-recetas.md).

## Alternativas
- *Una función con todas las fórmulas*: más corta hoy, pero cada señal nueva toca código probado.
- *Pesos configurables por el usuario*: interesante más adelante, prematuro sin datos de uso.

## Consecuencias
- Una señal nueva es un fichero nuevo y un cambio en el provider (Open/Closed).
- Cada estrategia se prueba aislada.
- Cambiar pesos es una decisión de producto: requiere actualizar `FUNCIONALIDADES.md` y los tests.
