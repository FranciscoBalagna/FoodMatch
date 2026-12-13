# Documentación de FoodMatch

Toda la documentación del proyecto vive aquí, junto al código, y se actualiza en el mismo pull request que el cambio que describe. Está numerada en el orden en que conviene leerla: **por qué existe la app → qué hace → cómo está hecha → por qué se hizo así**.

> **En una frase:** FoodMatch mira lo que tienes en la nevera y el congelador y te dice qué cocinar hoy, empezando por lo que se va a estropear antes.

## Mapa

| # | Carpeta | Documento | Qué responde |
| --- | --- | --- | --- |
| 1 | `01-mision/` | [MISION.md](01-mision/MISION.md) | ¿Qué problema real resuelve y para quién? |
| 2 | `02-producto/` | [FUNCIONALIDADES.md](02-producto/FUNCIONALIDADES.md) | ¿Qué hace la app hoy y qué hará? |
|   |  | [FLUJO-DESPENSA.md](02-producto/FLUJO-DESPENSA.md) | ¿Cómo se añaden alimentos y se ve la despensa en la app? (Fase 2) |
|   |  | [CATALOGO-INICIAL.md](02-producto/CATALOGO-INICIAL.md) | ¿Con qué ingredientes arranca la app? |
|   |  | [RECETAS-INICIALES.md](02-producto/RECETAS-INICIALES.md) | ¿Qué recetas de ejemplo trae la app? |
|   |  | [JERARQUIA-TEXTO.md](02-producto/JERARQUIA-TEXTO.md) | ¿Qué se lee primero en cada pantalla y con qué estilo? |
|   |  | [GLOSARIO.md](02-producto/GLOSARIO.md) | ¿Qué significa cada término (despensa activa, modo antojo, urgencia…)? |
| 3 | `03-tecnico/` | [ARQUITECTURA.md](03-tecnico/ARQUITECTURA.md) | ¿Cómo está construida y por qué? |
|   |  | [ESTRUCTURA.md](03-tecnico/ESTRUCTURA.md) | ¿Dónde está cada cosa en el repositorio? |
|   |  | [CALIDAD.md](03-tecnico/CALIDAD.md) | ¿Cómo se prueba y qué garantías hay? |
| 4 | `04-decisiones/` | [README.md](04-decisiones/README.md) | Registro de decisiones (ADR): qué se eligió, qué se descartó y por qué |

## Rutas de lectura según quién seas

- **Reclutador o entrevistador (10 min):** Misión → Funcionalidades → Arquitectura → Decisiones.
- **Desarrollador que se incorpora (30 min):** Estructura → Arquitectura → Calidad → Decisiones.

## Convenciones

1. **Español**, frases cortas, tablas cuando se compara. El código, los comentarios y los commits van en inglés ([ADR 0013](04-decisiones/0013-idioma-del-proyecto.md)).
2. **Cada cambio de comportamiento actualiza su documento** en el mismo PR (funcionalidad nueva → `FUNCIONALIDADES.md`; decisión técnica → ADR nuevo).
3. **Las decisiones no se reescriben**: si cambian, se crea un ADR nuevo que sustituye al anterior.
