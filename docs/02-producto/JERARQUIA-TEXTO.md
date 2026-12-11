# Jerarquía de texto y contenido

> **Estado:** guía para la Fase 2, aplicada en la app. Solo toca estilos de texto, orden del contenido y copys. No cambia flujos, pantallas ni navegación: la app todavía va a crecer y el UX se revisará entonces.

## Principio

En cada pantalla hay **una sola cosa que el usuario tiene que leer primero**. Todo lo demás se lee después o solo si hace falta. El color de tono (rojo, naranja) se reserva para lo que pide actuar; si todo tiene color, nada destaca.

| Pantalla | Lo primero que se lee | Lo segundo | Lo que puede pasar desapercibido |
| --- | --- | --- | --- |
| Hoy | Nombre de la receta | El motivo principal (qué rescata o qué falta) | El resto de motivos |
| Despensa | Nombre del alimento y cuándo caduca | La sección (urgencia) | La categoría |
| Añadir | Nombre del ingrediente | El botón `+` | La confirmación «Añadido · …» |
| Detalle | La caducidad | Dónde está | Categoría y fecha de alta |

## Escala de estilos

Solo estilos de texto del sistema, para que Dynamic Type funcione sin trabajo extra.

| Papel | Estilo | Color |
| --- | --- | --- |
| Título de pantalla | `navigationTitle` (grande en las pestañas, `inline` en hojas) | Primario |
| Título de fila o tarjeta | `.headline` en Hoy, `.body` en listas de la despensa | Primario |
| Dato clave de una fila (caducidad, motivo principal) | `.subheadline` con `.fontWeight(.medium)` y `.monospacedDigit()` | Color de tono si es urgente o un aviso; secundario si no |
| Dato de apoyo (categoría, motivos secundarios) | `.footnote` | `.secondary` |
| Confirmaciones efímeras | `.footnote` | `.secondary` (la respuesta háptica ya confirma) |
| Cabeceras de sección | Estilo por defecto de `List` | Color de tono solo en «Caducado», «Úsalo ya» y «Esta semana» |

**Tonos:** rojo = caduca hoy, mañana o ya caducó. Naranja = caduca esta semana o hay que descongelar. Verde = no se usa para texto; lo positivo va en secundario con su símbolo. Nunca color sin texto o símbolo.

## Cambios concretos

### Hoy (`TodayScreen`, `ReasonBadgeView`, `ReasonBadge`)

1. **Un motivo principal, el resto en una línea.** Hoy salen hasta tres motivos apilados, todos en `.subheadline` y con color, y pesan tanto como el nombre de la receta. Propuesta: el primer motivo (el orden ya lo decide el dominio) en `.subheadline` medio con su tono; los demás, juntos en una sola línea `.footnote` secundaria separados por « · », sin símbolo.
2. **«Falta: nata» deja de ser naranja.** Ahora que salen todas las recetas, muchas tarjetas tendrán un «Falta…» y el naranja de aviso se mezclaría con el de «caduca esta semana». Faltar algo es información, no urgencia: tono `neutral`.
3. **«Lo tienes todo» y «Nunca la has hecho» sin verde.** Tono `neutral`; el símbolo (`checkmark.circle`, `sparkles`) ya dice que es algo bueno. Así el único color fuerte de la lista es el de lo que caduca.
4. **Mensaje cuando la despensa está vacía.** Con todas las recetas visibles, la lista nunca queda vacía, pero sin despensa todas dirían «Faltan n ingredientes». Encima de la lista, una línea `.footnote` secundaria: «Añade lo que tienes en la Despensa para ver primero lo que puedes cocinar ya.»
5. **Texto del estado vacío.** «Cuando añadas recetas…» promete algo que la app aún no permite. Cambiar a «Todavía no hay recetas» con la descripción «Pronto podrás añadir las tuyas.»

### Despensa (`PantryRowView`, `PantryScreen`)

6. **La caducidad pesa más que la categoría.** Etiqueta de caducidad en `.subheadline` medio con `.monospacedDigit()`; con tono `neutral` («Más adelante», «Sin fecha», congelador) en `.secondary`. La categoría baja a `.footnote`.
7. **Un solo aviso de caducados.** Cuando todo está caducado se ven tres avisos rojos seguidos: el banner «Nada de esto cuenta…», la cabecera «Caducado» y su pie. Quitar el banner: la cabecera y el pie ya lo dicen.

### Añadir (`AddPantryItemSheet`)

8. **El `+` no debe competir con el nombre.** Con 50 ingredientes, 50 iconos `.title2` en color de acento dominan la lista. Bajar a `.imageScale(.large)` con la fuente por defecto de la fila; el área táctil se mantiene con `.frame(minWidth: 44, minHeight: 44)`.
9. **Confirmación discreta.** «Añadido · caduca el 15 dic» en `.footnote` secundaria en vez de verde.
10. **Plural.** «Dura en nevera: 1 días» → «1 día».

### Detalle de la unidad (`PantryItemDetailView`)

11. **Caducidad primero.** Hoy el formulario empieza por Categoría, Dónde y Añadido el, y la fecha, que es por lo que se entra, queda debajo. Orden nuevo: Caducidad → Dónde y Añadido el → acciones. La categoría sobra aquí (ya está en la fila).
12. **Calendario plegado.** El `DatePicker` gráfico siempre abierto ocupa media pantalla. Usar el estilo compacto (una fila con la fecha que abre el calendario al tocarla), igual que en Descongelar.

### Descongelar (`ThawSheet`)

13. **La pregunta, como título.** Ahora el título es el nombre del alimento y la pregunta va en la cabecera de sección, en versalitas pequeñas. Título: «Descongelar nata». Cabecera: «¿Hasta cuándo dura descongelado?». Pie en `.footnote`: «La fecha del envase ya no vale una vez descongelado.»

## Fuera de alcance

Tarjetas con swipe, imágenes de recetas, paleta de color propia y tipografía personalizada. Se decidirán con el diseño definitivo de «Hoy».
