# Glosario

| Término | En el código | Significado |
| --- | --- | --- |
| Despensa | `PantryState` | Lo que hay en casa ahora mismo, dividido en nevera y congelador |
| Activo / nevera | `activeIngredientIds` | Ingredientes listos para usar hoy |
| Congelado | `frozenIngredientIds` | Ingredientes a salvo de caducar, pero que necesitan descongelarse |
| Perecedero | `ExpirationType.high` | Ingrediente fresco con riesgo real de estropearse |
| Duradero | `ExpirationType.durable` | Conservas, pasta, legumbres: sin presión de tiempo |
| Nivel de esfuerzo | `lazinessLevel` | De 1 (ensamblar en 5 minutos) a 5 (elaborado, ensucia ollas). En los filtros es el máximo aceptado hoy |
| Modo antojo | `cravingMode` | «Me apetece algo concreto»: se ignora la despensa |
| Coincidencia | `matchPercentage` | Porcentaje de ingredientes de la receta disponibles en casa |
| Urgencia | `UrgencyScorer` | Cuánto rescata una receta ingredientes perecederos de la nevera |
| Variedad | `VarietyScorer` | Cuánto hace que no se cocina una receta (enfriamiento de 10 días) |
