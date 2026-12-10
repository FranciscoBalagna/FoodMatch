# Flujo de la despensa (Fase 2)

> **Estado:** propuesta de diseño para la Fase 2. Se apoya en el modelo del [ADR 0006](../04-decisiones/0006-caducidad-por-item.md) (`PantryItem` con caducidad opcional y vida típica por ingrediente). Las decisiones marcadas como **pendiente** necesitan el visto bueno del autor antes de construirse.

## Objetivo

Que registrar lo que hay en casa cueste menos que olvidarse de ello. Si añadir un yogur lleva más de dos toques, la despensa se queda desactualizada y el ranking deja de servir. Por eso:

1. **La fecha nunca es obligatoria.** Se propone una estimada y se corrige solo si hace falta.
2. **Lo urgente se ve primero.** La lista se ordena por lo que se va a estropear antes, igual que el ranking.
3. **Nada de colores como única señal.** Cada estado lleva texto y un símbolo.

## Mapa de pantallas

| Pantalla | Tipo | Desde dónde se llega |
| --- | --- | --- |
| Despensa | Pestaña principal | Barra de pestañas (pestaña «Despensa», junto a «Hoy») |
| Añadir a la despensa | Hoja (`sheet`) con buscador | Botón `+` de la barra superior de Despensa o del estado vacío |
| Detalle de la unidad | Hoja | Toque en una fila de la lista |
| Crear ingrediente | Hoja apilada sobre «Añadir» | Fila «Crear "…"» al final de la búsqueda |
| Descongelar | Hoja corta (`.medium`) | Acción de deslizar en el congelador |

**Navegación (decidido):** una `TabView` con dos pestañas, «Hoy» (el ranking con swipe) y «Despensa». Es el patrón estándar de iOS para dos áreas de igual peso y deja sitio para «Recetas» más adelante.

## 1. Lista de la despensa

### Estructura

- **Selector segmentado** arriba: `Nevera (n)` | `Congelador (n)`. Por defecto, Nevera.
- Una **fila por unidad** (`PantryItem`). Si hay dos packs de yogur con fechas distintas, se ven dos filas: es justo lo que permite el ADR 0006.
- Botón `+` en la barra superior.

### Secciones de la nevera

Ordenadas de más a menos urgente. Dentro de cada sección: por `expiresAt` ascendente, luego por nombre. Las secciones vacías no se muestran.

| Sección | Regla (días de calendario desde hoy) | Señal |
| --- | --- | --- |
| Caducado | `< 0` | Rojo · `exclamationmark.triangle.fill` · pie: «No cuenta para las recetas. Quítalo cuando lo tires.» |
| Úsalo ya | `0` o `1` | Rojo · `clock.badge.exclamationmark` |
| Esta semana | `2...6` | Naranja · `clock` |
| Más adelante | `>= 7` | Color secundario, sin símbolo |
| Sin fecha | `expiresAt == nil` | Color secundario · `questionmark.circle` |

Los umbrales coinciden con la urgencia del ranking (máxima a 1 día, nula a partir de 7), así que lo que el usuario ve arriba es lo que el ranking intenta rescatar.

### Secciones del congelador

Una sola lista, ordenada por `addedAt` descendente, con el texto «Congelado hace n días». La fecha de caducidad no se muestra porque no cuenta mientras está congelado.

### Contenido de una fila

- **Título:** nombre del ingrediente.
- **Subtítulo:** categoría.
- **A la derecha:** etiqueta de caducidad relativa:

| Días | Texto |
| --- | --- |
| `< -1` | «Caducó hace n días» |
| `-1` | «Caducó ayer» |
| `0` | «Caduca hoy» |
| `1` | «Caduca mañana» |
| `2...6` | «En n días» |
| `>= 7` | Fecha corta: «15 dic» |
| sin fecha | «Sin fecha» |

Los días se calculan con `PantryItem.daysUntilExpiration(asOf:calendar:)` usando el reloj y el `Calendar` inyectados, nunca `Date.now` en la vista.

### Acciones

| Gesto | Nevera | Congelador |
| --- | --- | --- |
| Deslizar a la izquierda (completo) | «Quitar» (lo he usado o tirado). Sin confirmación | «Quitar» |
| Deslizar a la derecha | «Congelar», solo si el ingrediente es `isFreezerFriendly` | «Descongelar» → hoja de descongelar |
| Toque | Detalle de la unidad | Detalle de la unidad |
| Pulsación larga | Menú contextual con las mismas acciones | Ídem |

El menú contextual y las acciones de accesibilidad repiten los gestos: deslizar no puede ser la única forma de hacer algo.

## 2. Añadir a la despensa

Hoja con lista buscable (`.searchable`) del catálogo de ingredientes, agrupada por categoría.

### Camino rápido (un toque)

Cada fila del buscador tiene un botón `+` a la derecha. Al pulsarlo:

1. Se llama a `AddPantryItemUseCase.execute(ingredientId:)`: va a la nevera con la caducidad estimada (`addedAt + defaultShelfLifeDays`, o sin fecha si el ingrediente no tiene vida típica).
2. Respuesta háptica de éxito y la fila muestra durante unos segundos «Añadido · caduca el 15 dic».
3. La hoja sigue abierta para añadir más cosas seguidas (el caso real es volver de la compra).

### Camino completo (toque en el nombre)

Abre un formulario corto:

| Campo | Control | Por defecto |
| --- | --- | --- |
| Dónde | Segmentado Nevera / Congelador (Congelador solo si `isFreezerFriendly`) | Nevera |
| Caducidad | Fila con el texto «15 dic (estimada)» que despliega un `DatePicker` gráfico, más un interruptor «Sin fecha» | La estimada. En el congelador no se muestra |
| | Rango del selector: de hoy a dentro de dos años. No se permiten fechas pasadas | |

Botón principal «Añadir». Al añadir, la hoja vuelve al buscador.

### Ingrediente que no está en el catálogo

Si la búsqueda no encuentra nada, la última fila es «Crear "texto buscado"», que abre:

| Campo | Control | Por defecto |
| --- | --- | --- |
| Nombre | Texto | Lo buscado |
| Categoría | Selector con una lista cerrada (Frutas y verduras, Lácteos, Carne y pescado, Despensa, Congelados, Otros) | Otros |
| Tipo | Segmentado «Fresco» / «Larga duración» (`ExpirationType.high` / `.durable`) | Fresco |
| Se puede congelar | Interruptor | Desactivado |
| Dura en nevera | `Stepper` en días, solo si es fresco | 5 días |

Al guardar se crea el ingrediente y se vuelve al formulario de añadir con él seleccionado.

## 3. Detalle de la unidad

Hoja con: nombre y categoría, ubicación (segmentado), caducidad (`DatePicker` + «Sin fecha», solo en nevera), «Añadido el …» y un botón destructivo «Quitar de la despensa». Los cambios de fecha se guardan con `PantryRepository.update(_:)`.

## 4. Descongelar

Hoja corta: «¿Hasta cuándo dura descongelado?». Propone la fecha estimada desde hoy (`AddPantryItemUseCase.estimatedExpiration(for:addedAt:calendar:)` con la fecha actual), con la opción «Sin fecha». Confirmar llama a `moveToFridge(itemId:expiresAt:)`. La fecha del envase original no se reutiliza (ADR 0006).

## 5. Estados vacíos

Con `ContentUnavailableView`:

| Situación | Título | Texto | Acción |
| --- | --- | --- | --- |
| Despensa vacía (primera vez) | «Tu nevera está vacía» | «Añade lo que tienes en casa y te diré qué cocinar con ello.» | Botón «Añadir alimentos» |
| Congelador vacío | «Nada en el congelador» | «Congela lo que no vayas a usar a tiempo deslizando a la derecha en la nevera.» | Ninguna |
| Búsqueda sin resultados | `ContentUnavailableView.search` | | Fila «Crear "…"» |
| Nevera con todo caducado | Se ve la sección «Caducado» y, encima, el aviso «Nada de esto cuenta para las recetas.» | | |

## 6. Accesibilidad

- **VoiceOver:** cada fila se lee como un solo elemento: «Nata, Lácteos, caduca en 2 días». Las acciones de deslizar se exponen como `accessibilityActions`.
- **Dynamic Type:** la etiqueta de caducidad pasa debajo del nombre en tamaños de accesibilidad, en vez de truncarse.
- **Color:** rojo y naranja siempre acompañados de símbolo y texto. Contraste revisado en modo claro y oscuro.

## Fuera de alcance en la Fase 2

Cantidades, escáner de códigos de barras, lista de la compra, avisos de caducidad por notificación y «recientes» en el buscador. Todos encajan con la promesa, pero ninguno es necesario para que el ranking funcione con datos reales.

## Decisiones pendientes

| Tema | Propuesta | Por qué importa |
| --- | --- | --- |
| Catálogo inicial | Incluir unos 50 ingredientes comunes con su vida típica, cargados en el primer arranque | Sin catálogo, el primer uso obliga a crear cada ingrediente a mano y el camino rápido no existe |
| Marcar fechas estimadas | No distinguirlas en la Fase 2: el ADR 0006 guarda solo la fecha resultante | Distinguirlas pide un campo nuevo en el esquema (nivel 3). Se puede añadir si en pruebas confunde |
