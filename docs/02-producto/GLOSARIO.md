# Glosario

| Término | En el código | Significado |
| --- | --- | --- |
| Despensa | `PantryState` | Lo que hay en casa ahora mismo: una lista de unidades |
| Unidad | `PantryItem` | Una unidad de un ingrediente (un pack de yogures, una bolsa de espinacas), con su ubicación y su caducidad opcional |
| Activo / nevera | `StorageLocation.fridge` | Listo para usar hoy, si no ha caducado |
| Congelado | `StorageLocation.freezer` | A salvo de caducar, pero necesita descongelarse. Su fecha no cuenta |
| Caducidad | `expiresAt` | Fecha de caducidad de una unidad. Lo que caduca hoy aún se puede usar; desde mañana, no |
| Estado de caducidad | `ExpirationStatus` | Cómo se presenta una unidad: caducado, úsalo ya (hoy o mañana), esta semana (2 a 6 días), más adelante (7 o más), sin fecha o congelado |
| Vida típica | `defaultShelfLifeDays` | Días que suele durar un ingrediente en nevera. Sirve para estimar la caducidad si no se introduce |
| Perecedero | `ExpirationType.high` | Ingrediente fresco con riesgo real de estropearse |
| Duradero | `ExpirationType.durable` | Conservas, pasta, legumbres: sin presión de tiempo |
| Nivel de esfuerzo | `lazinessLevel` | De 1 (ensamblar en 5 minutos) a 5 (elaborado, ensucia ollas). En los filtros es el máximo aceptado hoy |
| Modo antojo | `cravingMode` | «Me apetece algo concreto»: se ignora la despensa |
| Coincidencia | `matchPercentage` | Porcentaje de ingredientes de la receta disponibles en casa |
| Urgencia | `UrgencyScorer` | Cuánto rescata una receta ingredientes de la nevera a punto de caducar (máxima a 1 día, nula a partir de 7) |
| Variedad | `VarietyScorer` | Cuánto hace que no se cocina una receta (enfriamiento de 10 días) |
